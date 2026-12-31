module AiEval
  # Reads traces in OpenTelemetry's JSON (the answer of Jaeger's /api/v3/traces) and says what a person would look for:
  # how long analyst calls take, what they cost, which was the slowest and which failed, each with its steps.
  class TraceReport
    # USD per million tokens, input and output, paid standard tier (https://ai.google.dev/gemini-api/docs/pricing, read
    # 2026-12-31). The demo runs on the free tier, so this is what the same calls would cost.
    PRICES = { "gemini-3.1-flash-lite" => [ 0.25, 1.50 ], "gemini-3.5-flash-lite" => [ 0.30, 2.50 ] }.freeze

    STATUS_ERROR = 2

    Span = Struct.new(:trace_id, :id, :parent, :name, :start, :ms, :status, :tags, keyword_init: true) do
      def failed? = status["code"] == STATUS_ERROR
      def tokens = [ tags["gen_ai.usage.input_tokens"].to_i, tags["gen_ai.usage.output_tokens"].to_i ]
      def model_call? = tags.key?("gen_ai.request.model")
    end

    def initialize(response)
      raw = response.fetch("result").fetch("resourceSpans").flat_map { |r| r["scopeSpans"] }.flat_map { |s| s["spans"] }
      @traces = raw.map { |span| read(span) }.group_by(&:trace_id).values
                   .select { |trace| root(trace).name.start_with?("analyst.") }.sort_by { |trace| root(trace).ms }
    end

    def to_s
      return "no analyst traces" if @traces.empty?

      costs = @traces.filter_map { |trace| cost(trace) }
      lines = [ "traces: #{@traces.size}, failed: #{failed.size}",
                "latency: median #{percentile(50)} ms, 95th percentile #{percentile(95)} ms" ]
      lines << format("cost per answered call: mean $%.6f, highest $%.6f (%d calls)", costs.sum / costs.size, costs.max, costs.size) if costs.any?
      lines += [ "", "slowest:", tree(@traces.last) ]
      failed.each { |trace| lines += [ "", "failed:", tree(trace) ] }
      lines.join("\n")
    end

    private

    def failed = @traces.select { |trace| root(trace).failed? }

    def root(trace) = trace.find { |span| span.parent.nil? } || trace.first

    # Nearest rank, so the figure is always a call that happened.
    def percentile(rank) = root(@traces[(rank / 100.0 * @traces.size).ceil - 1]).ms

    # nil when no model call reported tokens; an unknown model raises, because a guessed price is worse than none.
    def cost(trace)
      calls = trace.select { |span| span.model_call? && span.tokens.sum.positive? }
      return nil if calls.empty?

      calls.sum { |span| span.tokens.zip(PRICES.fetch(span.tags["gen_ai.request.model"])).sum { |count, price| count * price / 1_000_000.0 } }
    end

    def tree(trace, span = root(trace), depth = 1)
      details = [ "#{span.ms} ms", ("#{span.tokens.first} in, #{span.tokens.last} out" if span.tokens.sum.positive?),
                  span.tags["error.type"], span.tags["analyst.action"], (span.status["message"] if span.failed? && depth == 1) ]
      children = trace.select { |child| child.parent == span.id }.sort_by(&:start)
      [ "#{'  ' * depth}#{span.name}: #{details.compact.join(', ')}", *children.map { |child| tree(trace, child, depth + 1) } ].join("\n")
    end

    # A value is one typed pair, for example { "intValue" => "700" }; 64-bit numbers arrive as strings.
    def read(span)
      start, finish = span.values_at("startTimeUnixNano", "endTimeUnixNano").map(&:to_i)
      Span.new(trace_id: span["traceId"], id: span["spanId"], parent: span["parentSpanId"].presence, name: span["name"],
               start: start, ms: ((finish - start) / 1_000_000.0).round, status: span["status"].to_h,
               tags: span["attributes"].to_a.to_h { |pair| [ pair["key"], pair["value"].values.first ] })
    end
  end
end
