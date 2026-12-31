require "test_helper"

class TraceReportTest < ActiveSupport::TestCase
  def span(id, name, ms, parent: nil, start: 0, **tags)
    { "spanID" => id, "operationName" => name, "startTime" => start, "duration" => ms * 1000,
      "references" => parent ? [ { "refType" => "CHILD_OF", "spanID" => parent } ] : [],
      "tags" => tags.map { |key, value| { "key" => key.to_s, "value" => value } } }
  end

  def call(ms, model: "gemini-3.5-flash-lite", **tags)
    span("c", "generate_content #{model}", ms, parent: "r", "gen_ai.request.model": model, **tags)
  end

  def answered(ms) = [ span("r", "analyst.verdict", ms, "analyst.action": "review"), call(ms - 1, "gen_ai.usage.input_tokens": 1_000, "gen_ai.usage.output_tokens": 100) ]

  def report(*traces) = AiEval::TraceReport.new({ "data" => traces.map { |spans| { "spans" => spans } } }).to_s

  test "names the slowest and the failed call with their steps, and prices the answered ones" do
    failed = [ span("r", "analyst.verdict", 51, "otel.status_code": "ERROR", "otel.status_description": "Gemini request failed: Net::ReadTimeout"),
               call(50, "error.type": "Net::ReadTimeout", "otel.status_code": "ERROR") ]
    text = report(answered(900), answered(2_400), failed)

    assert_includes text, "traces: 3, failed: 1"
    assert_includes text, "median 900 ms, 95th percentile 2400 ms"
    # 1,000 in at $0.30 and 100 out at $2.50 per million.
    assert_includes text, "mean $0.000550, highest $0.000550 (2 calls)"
    assert_match(/slowest:\n  analyst.verdict: 2400 ms, review\n    generate_content gemini-3.5-flash-lite: 2399 ms, 1000 in, 100 out/, text)
    assert_match(/failed:\n  analyst.verdict: 51 ms, Gemini request failed: Net::ReadTimeout\n    generate_content gemini-3.5-flash-lite: 50 ms, Net::ReadTimeout/, text)
  end

  test "a model without a known price raises instead of guessing" do
    trace = [ span("r", "analyst.verdict", 10), call(9, model: "gemini-unknown", "gen_ai.usage.input_tokens": 1) ]
    assert_raises(KeyError) { report(trace) }
  end

  test "ignores traces that are not analyst calls" do
    assert_equal "no analyst traces", report([ span("r", "generate_content x", 5) ])
  end
end
