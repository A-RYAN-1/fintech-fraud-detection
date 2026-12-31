module AiEval
  # Reads the answer of Jaeger's /api/traces and says what a person would look for: how long analyst calls take, what
  # they cost, which was the slowest and which failed, each with its steps.
  class TraceReport
    # USD per million tokens, input and output, paid standard tier (https://ai.google.dev/gemini-api/docs/pricing, read
    # 2026-12-31). The demo runs on the free tier, so this is what the same calls would cost.
    PRICES = { "gemini-3.1-flash-lite" => [ 0.25, 1.50 ], "gemini-3.5-flash-lite" => [ 0.30, 2.50 ] }.freeze

    Span = Struct.new(:id, :parent, :name, :start, :ms, :tags, keyword_init: true) do
      def failed? = tags["otel.status_code"] == "ERROR"
      def tokens = [ tags["gen_ai.usage.input_tokens"].to_i, tags["gen_ai.usage.output_tokens"].to_i ]
      def model_call? = tags.key?("gen_ai.request.model")
    end

    def initialize(jaeger)
      @traces = jaeger.fetch("data").map { |trace| spans(trace) }.select { |trace| root(trace).name.start_with?("analyst.") }
                      .sort_by { |trace| root(trace).ms }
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
                  span.tags["error.type"], span.tags["analyst.action"], (span.tags["otel.status_description"] if span.failed? && depth == 1) ]
      children = trace.select { |child| child.parent == span.id }.sort_by(&:start)
      [ "#{'  ' * depth}#{span.name}: #{details.compact.join(', ')}", *children.map { |child| tree(trace, child, depth + 1) } ].join("\n")
    end

    def spans(trace)
      trace.fetch("spans").map do |span|
        Span.new(id: span["spanID"], parent: span["references"].to_a.find { |r| r["refType"] == "CHILD_OF" }&.dig("spanID"),
                 name: span["operationName"], start: span["startTime"], ms: (span["duration"] / 1000.0).round,
                 tags: span["tags"].to_h { |tag| [ tag["key"], tag["value"] ] })
      end
    end
  end
end
