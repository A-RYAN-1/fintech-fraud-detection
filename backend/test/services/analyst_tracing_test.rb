require "test_helper"

class AnalystTracingTest < ActiveSupport::TestCase
  Response = Struct.new(:body)
  FACTS = { amount_band_usd: "1,000 to 5,000", rules_decision: "review" }.freeze
  VERDICT = { action: "review", confidence: 0.8, explanation: "Secret wording the trace must not carry." }.freeze
  USAGE = { promptTokenCount: 700, candidatesTokenCount: 90, thoughtsTokenCount: 10 }.freeze

  setup do
    @spans = OpenTelemetry::SDK::Trace::Export::InMemorySpanExporter.new
    provider = OpenTelemetry::SDK::Trace::TracerProvider.new
    provider.add_span_processor(OpenTelemetry::SDK::Trace::Export::SimpleSpanProcessor.new(@spans))
    @previous = OpenTelemetry.tracer_provider
    OpenTelemetry.tracer_provider = provider
  end

  teardown { OpenTelemetry.tracer_provider = @previous }

  # A real GeminiClient with only the network replaced: each answer is a body to return or an error to raise.
  def client(*answers, fallback_models: "")
    client = GeminiClient.new(api_key: "k", model: "main-model", fallback_models: fallback_models)
    client.define_singleton_method(:post) do |_url, _body|
      answer = answers.shift
      raise answer if answer.is_a?(GeminiClient::Error)

      Response.new(answer)
    end
    client
  end

  def answer(usage: USAGE)
    { candidates: [ { content: { parts: [ { text: VERDICT.to_json } ] } } ], usageMetadata: usage }.compact.to_json
  end

  def verdict(client, guard: AnalystGuard.new)
    AiAnalyst.new(client: client, guard: guard, sleeper: ->(_seconds) { }).verdict(FACTS)
  end

  def spans = @spans.finished_spans
  def root = spans.find { |span| span.name == "analyst.verdict" }
  def calls = spans.select { |span| span.name.start_with?("generate_content") }
  def error?(span) = span.status.code == OpenTelemetry::Trace::Status::ERROR

  test "a verdict is one trace: the analyst call with the model call under it, tokens included" do
    assert_equal "review", verdict(client(answer))[:action]

    assert_equal [ "generate_content main-model", "analyst.verdict" ], spans.map(&:name)
    assert_equal root.span_id, calls.first.parent_span_id
    assert_equal root.trace_id, calls.first.trace_id
    assert_equal "review", root.attributes["analyst.action"]
    assert_equal true, root.attributes["analyst.answered"]
    assert_equal 700, calls.first.attributes["gen_ai.usage.input_tokens"]
    assert_equal 100, calls.first.attributes["gen_ai.usage.output_tokens"]
  end

  test "a retry and a fallback each show as their own model call" do
    busy = GeminiClient::Error.new("Gemini returned 503", status: 503)
    assert verdict(client(busy, answer))
    assert_equal [ "503", nil ], calls.map { |span| span.attributes["error.type"] }
    assert_not error?(root)

    @spans.reset
    assert verdict(client(busy, answer, fallback_models: "spare-model"))
    assert_equal %w[main-model spare-model], calls.map { |span| span.attributes["gen_ai.request.model"] }
  end

  test "a failed call marks the trace as failed with the reason, and the verdict is still nil" do
    guard = AnalystGuard.new
    assert_nil verdict(client(GeminiClient::Error.new("Gemini returned 400", status: 400)), guard: guard)

    assert error?(root)
    assert_equal "Gemini returned 400", root.status.description
    assert_equal "400", calls.first.attributes["error.type"]
    assert_equal 1, guard.snapshot[:failures]
  end

  test "a skipped call leaves a trace with the reason and no model call" do
    guard = AnalystGuard.new(capacity: 0, refill_per_minute: 0)
    assert_nil verdict(client(answer), guard: guard)

    assert_equal "rate_limited", root.attributes["analyst.skipped"]
    assert_empty calls
  end

  test "spans never carry the facts, the prompt or what the AI wrote" do
    verdict(client(answer))
    recorded = spans.map { |span| [ span.name, span.attributes, span.events, span.status.description ] }.inspect

    assert_not_includes recorded, "Secret wording"
    assert_not_includes recorded, "1,000 to 5,000"
  end

  test "an answer without usage or with unreadable JSON behaves as before" do
    assert_equal "review", verdict(client(answer(usage: nil)))[:action]
    assert_nil verdict(client("not json"))
  end

  test "the span log writes the trace ids, duration, attributes and error on one line" do
    verdict(client(GeminiClient::Error.new("Gemini returned 400", status: 400)))
    lines = []
    logger = Object.new
    logger.define_singleton_method(:info) { |line| lines << line }
    replace_class_method(Rails, :logger, -> { logger }) { SpanLog.new.export(spans) }

    call, parent = lines
    assert_equal "span", call[:event]
    assert_equal parent[:span_id], call[:parent_span_id]
    assert_equal parent[:trace_id], call[:trace_id]
    assert_not parent.key?(:parent_span_id)
    assert_equal "Gemini returned 400", parent[:error]
    assert_equal "400", call[:"error.type"]
    assert_operator parent[:duration_ms], :>=, 0
  end
end
