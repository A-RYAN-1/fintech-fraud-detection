# The AI analyst: reads the facts the rules and the model produced for one transaction and returns a structured
# verdict (action, confidence, plain-language explanation). It is advisory in this layer and bounded in three ways:
#   - it sees only enumerated facts (bands, rule names, labels), never ids, emails, IPs or device ids;
#   - its answer is validated against a closed schema, anything else is discarded;
#   - any failure (not configured, timeout, 429, bad JSON) returns nil and the rules decision stands alone.
# Set AI_ANALYST_ENABLED=false to switch it off without a deploy.
# Resilience (AnalystGuard): a token bucket and a circuit breaker skip the call when it would only fail, and one
# retry (MAX_RETRIES) is allowed for a quick 429 or 5xx, never for a timeout, and only within RETRY_BUDGET seconds.
class AiAnalyst
  MAX_RETRIES = 1
  RETRY_BUDGET = 3.0
  MAX_BACKOFF = 2.0
  BACKOFF = 0.4

  ACTIONS = %w[approve review block].freeze
  STATUS_TO_ACTION = { success: "approve", flagged: "review", blocked: "block" }.freeze
  MAX_EXPLANATION = 400
  SIGNALS = %w[amount device velocity time_of_day history rule_hit model_reason linked_accounts].freeze
  IMPACTS = %w[raises_risk lowers_risk neutral].freeze
  MAX_TIMELINE = 6
  MAX_DETAIL = 160

  SCHEMA = {
    type: "OBJECT",
    properties: {
      action: { type: "STRING", enum: ACTIONS },
      confidence: { type: "NUMBER" },
      explanation: { type: "STRING" },
      timeline: {
        type: "ARRAY",
        items: {
          type: "OBJECT",
          properties: {
            signal: { type: "STRING", enum: SIGNALS },
            impact: { type: "STRING", enum: IMPACTS },
            detail: { type: "STRING" }
          },
          required: %w[signal impact detail]
        }
      }
    },
    required: %w[action confidence explanation]
  }.freeze

  SYSTEM = <<~TEXT.freeze
    You are a payment risk analyst for a card and wallet checkout. You receive structured facts about one
    transaction: the rules engine result, a statistical risk model result and behaviour signals. Decide whether to
    approve it, send it to human review, or block it.
    Rules: use only the facts given; do not invent data; prefer review over block unless several strong signals
    agree; approve when the signals are weak or absent. confidence is your certainty from 0 to 1. explanation is
    one or two plain sentences for a human reviewer that name the signals you relied on.
    timeline is the evidence behind the verdict, at most six entries ordered from the strongest signal to the
    weakest. Each entry names one signal from the facts (amount, device, velocity, time_of_day, history, rule_hit,
    model_reason, linked_accounts), says whether it raises risk, lowers risk or is neutral, and states the fact in one short phrase.
    linked_accounts counts other accounts that paid from the same device in the last 30 days, and how many of them had a
    payment voided by a person. A link alone is weak (households share devices); links to accounts a person voided are strong.
  TEXT

  # Ask the analyst (AskAnalyst): one turn about a stored case, from the same facts, with a closed set of questions.
  QUESTIONS = %w[why change].freeze
  MAX_ANSWER = 500
  ASK_SCHEMA = { type: "OBJECT", properties: { answer: { type: "STRING" } }, required: %w[answer] }.freeze
  ASK_SYSTEM = <<~TEXT.freeze
    You are a payment risk analyst answering one question from a human reviewer about one payment. You receive the
    same structured facts the verdict was based on. Use only those facts; do not invent data; do not give a new
    decision and do not claim the decision changed. Answer in at most three plain sentences, under 400 characters.
    why: explain only why the rules decision and the facts point the way they do, naming the strongest signals;
    do not say what would change the case.
    change: say which facts, if different, would move the case toward approve and which toward block, as conditions
    a reviewer could check (for example a trusted device, a lower amount, no linked accounts a person voided).
  TEXT

  # Case narrative (CaseNarrative): a short regulator-style write-up of one stored case, from the same facts.
  MAX_NARRATIVE_SUMMARY = 600
  MAX_NARRATIVE_ITEM = 180
  MAX_NARRATIVE_ITEMS = 5
  NARRATIVE_SCHEMA = {
    type: "OBJECT",
    properties: {
      summary: { type: "STRING" },
      indicators: { type: "ARRAY", items: { type: "STRING" } },
      reviewer_checks: { type: "ARRAY", items: { type: "STRING" } }
    },
    required: %w[summary indicators reviewer_checks]
  }.freeze
  NARRATIVE_SYSTEM = <<~TEXT.freeze
    You are a payment risk analyst drafting the case narrative a reviewer attaches to a held payment, in the plain
    style of a suspicious activity report: factual, no accusation, no speculation. You receive the structured facts
    the verdict was based on. Use only those facts; do not invent data and do not give or change a decision.
    summary: two or three sentences saying what was held and why, under 500 characters.
    indicators: up to five short statements of the observed risk indicators, each grounded in one fact.
    reviewer_checks: up to four things a person should verify before deciding (for example confirm the device with
    the customer); they are checks, not decisions.
  TEXT

  AMOUNT_BANDS = [ [ 50, "under 50" ], [ 250, "50 to 250" ], [ 1_000, "250 to 1,000" ], [ 5_000, "1,000 to 5,000" ] ].freeze

  def self.enabled?
    ENV.fetch("AI_ANALYST_ENABLED", "true") != "false" && GeminiClient.configured?
  end

  def self.amount_band(amount)
    AMOUNT_BANDS.each { |limit, label| return label if amount < limit }
    "5,000 and above"
  end

  # The verdict sits in the payment path, so its call keeps GeminiClient's short timeout. Ask the analyst and the case
  # narrative run only when a reviewer clicks and write longer text, so they may wait up to INTERACTIVE_TIMEOUT seconds.
  INTERACTIVE_TIMEOUT = 20

  def initialize(client: nil, guard: AnalystGuard.instance, sleeper: ->(seconds) { sleep(seconds) },
                 client_factory: ->(**options) { GeminiClient.new(**options) })
    @client = client
    @client_factory = client_factory
    @guard = guard
    @sleeper = sleeper
  end

  # facts: see AiFactsBuilder. Returns { action:, confidence:, explanation:, model: } or nil.
  def verdict(facts)
    traced("verdict") do |span|
      client = @client || @client_factory.call
      payload = facts.to_json
      raw = generate_with_retry(client, "Transaction facts (JSON):\n#{payload}")
      result = parse(raw, client.model)
      # The facts-only payload is the whole input; its size is stored and logged so the pruning claim is measured.
      next unless result

      result[:payload_bytes] = payload.bytesize
      ground(result, facts)
      span.add_attributes("analyst.action" => result[:action], "analyst.grounding" => result[:grounding][:status])
      Rails.logger.info("AI analyst verdict action=#{result[:action]} payload_bytes=#{payload.bytesize} timeline=#{result[:timeline].size}")
      result
    end
  end

  # One question about a case. Returns { answer:, model: } or nil on any skip or failure (the caller falls back).
  def answer(facts, question)
    return nil unless QUESTIONS.include?(question.to_s)

    traced("answer") do
      client = @client || @client_factory.call(timeout: INTERACTIVE_TIMEOUT)
      prompt = "Question: #{question}\nCase facts (JSON):\n#{facts.to_json}"
      raw = generate_with_retry(client, prompt, system: ASK_SYSTEM, schema: ASK_SCHEMA)
      text = raw.is_a?(Hash) ? raw["answer"].to_s.squish : ""
      { answer: text.truncate(MAX_ANSWER), model: client.model } if text.present?
    end
  end

  # A case narrative from the facts. Returns { summary:, indicators:, reviewer_checks:, model: } or nil on any skip or failure.
  def narrative(facts)
    traced("narrative") do
      client = @client || @client_factory.call(timeout: INTERACTIVE_TIMEOUT)
      raw = generate_with_retry(client, "Case facts (JSON):\n#{facts.to_json}", system: NARRATIVE_SYSTEM, schema: NARRATIVE_SCHEMA)
      parse_narrative(raw)&.merge(model: client.model)
    end
  end

  private

  # Runs one analyst call behind the guard, as one span; each model call under it is a child span (GeminiClient). A skip
  # or failure returns nil. Spans carry names, timings, counts and error types, never the facts or what the AI wrote.
  def traced(operation)
    return nil unless @client || self.class.enabled?

    OpenTelemetry.tracer_provider.tracer("sentrix.analyst").in_span("analyst.#{operation}") do |span|
      skipped = @guard.acquire
      unless skipped == :ok
        span.set_attribute("analyst.skipped", skipped.to_s)
        Rails.logger.info("AI analyst #{operation} skipped: #{skipped}")
        next
      end

      result = yield span
      span.set_attribute("analyst.answered", !result.nil?)
      result
    rescue GeminiClient::Error => e
      @guard.failure(e.message)
      span.status = OpenTelemetry::Trace::Status.error(e.message)
      Rails.logger.warn("AI analyst #{operation} skipped: #{e.message}")
      nil
    end
  end

  # The explanation and the timeline details must cite nothing outside the facts (AnalystGrounding). The action stays:
  # it can only escalate a payment to a person, never lift a hold. When the wording fails the check it is replaced by
  # a sentence built from the facts and the timeline is dropped, so no invented claim reaches a reviewer.
  def ground(result, facts)
    check = AnalystGrounding.check([ result[:explanation], *result[:timeline].map { |entry| entry[:detail] } ], facts)
    result[:grounding] = check.to_h
    return if check.passed

    result[:explanation] = replacement_explanation(facts)
    result[:timeline] = []
  end

  def replacement_explanation(facts)
    rules = Array(facts[:rules_triggered])
    fired = rules.empty? ? "no rule fired" : "rules fired: #{rules.join(', ')}"
    "The analyst's wording was replaced because it cited something that is not in the case facts. "       "Rules decision: #{facts[:rules_decision]}, risk score #{facts[:rules_risk_score]}; #{fired}."
  end

  def parse_narrative(raw)
    return nil unless raw.is_a?(Hash)

    summary = raw["summary"].to_s.squish
    return nil if summary.blank?

    { summary: summary.truncate(MAX_NARRATIVE_SUMMARY), indicators: narrative_items(raw["indicators"]),
      reviewer_checks: narrative_items(raw["reviewer_checks"]) }
  end

  def narrative_items(raw)
    return [] unless raw.is_a?(Array)

    raw.filter_map { |item| item.is_a?(String) && item.squish.presence&.truncate(MAX_NARRATIVE_ITEM) }.first(MAX_NARRATIVE_ITEMS)
  end

  # One call, plus at most MAX_RETRIES more for a quick retryable refusal; the guard sees one success or one failure.
  def generate_with_retry(client, prompt, system: SYSTEM, schema: SCHEMA)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    attempts = 0
    begin
      raw = client.generate_json(system: system, prompt: prompt, schema: schema)
      @guard.success
      raw
    rescue GeminiClient::Error => e
      elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
      raise unless e.retryable? && attempts < MAX_RETRIES && elapsed < RETRY_BUDGET && @guard.acquire_retry

      attempts += 1
      @sleeper.call(backoff(e, attempts))
      retry
    end
  end

  def backoff(error, attempt)
    wait = error.retry_after || (BACKOFF * attempt)
    (wait + rand * 0.2).clamp(0.0, MAX_BACKOFF)
  end

  def parse(raw, model)
    return nil unless raw.is_a?(Hash)

    action = raw["action"].to_s
    confidence = raw["confidence"]
    explanation = raw["explanation"].to_s.squish
    return nil unless ACTIONS.include?(action) && confidence.is_a?(Numeric) && explanation.present?

    { action: action, confidence: confidence.to_f.clamp(0.0, 1.0).round(2), explanation: explanation.truncate(MAX_EXPLANATION),
      timeline: parse_timeline(raw["timeline"]), model: model }
  end

  # Entries outside the closed signal and impact sets are dropped one by one; a bad timeline never voids the verdict.
  def parse_timeline(raw)
    return [] unless raw.is_a?(Array)

    raw.filter_map do |entry|
      next unless entry.is_a?(Hash)

      signal = entry["signal"].to_s
      impact = entry["impact"].to_s
      detail = entry["detail"].to_s.squish
      next unless SIGNALS.include?(signal) && IMPACTS.include?(impact) && detail.present?

      { signal: signal, impact: impact, detail: detail.truncate(MAX_DETAIL) }
    end.first(MAX_TIMELINE)
  end
end
