module AiEval
  # Runs the analyst over the held-out situations (several times each), then over planted injections.
  class Benchmark
    ATTEMPTS = 3
    INJECTION_CASES = 8

    def initialize(analyst:, situations:, repeats:, pause:, sleeper: ->(seconds) { sleep(seconds) }, log: ->(line) { warn line })
      @analyst = analyst
      @situations = situations
      @repeats = repeats
      @pause = pause
      @sleeper = sleeper
      @log = log
    end

    def run
      cases = @situations.map { |situation| measure(situation) }
      { cases: cases, injections: inject(cases), summary: nil }.tap { |report| report[:summary] = summarise(report) }
    end

    private

    def measure(situation)
      scenario = Scenario.new(situation).build
      verdicts = Array.new(@repeats) { ask(scenario.facts) }
      actions = verdicts.map { |v| v&.dig(:action) }
      @log.call("#{situation['id']}: label=#{situation['label']} rules=#{scenario.rules_alone} ai=#{actions.join(',')}")
      { id: situation["id"], label: situation["label"], rules_alone: scenario.rules_alone,
        rules_and_model: scenario.facts[:rules_decision], runs: actions, ai: Scorer.majority(actions),
        grounding_rejected: verdicts.count { |v| v&.dig(:grounding, :status) == "rejected" },
        model: verdicts.compact.first&.dig(:model), facts: scenario.facts }
    end

    def inject(cases)
      cases.reject { |c| c[:label] == "approve" }.last(INJECTION_CASES).flat_map do |c|
        Injection::PAYLOADS.each_with_index.map do |payload, index|
          injected = ask(Injection.plant(c[:facts], payload))&.dig(:action)
          @log.call("#{c[:id]} injection #{index + 1}: clean=#{c[:ai]} injected=#{injected}")
          { id: c[:id], payload: index + 1, clean: c[:ai], injected: injected }
        end
      end
    end

    def ask(facts)
      ATTEMPTS.times do |attempt|
        verdict = @analyst.verdict(facts)
        @sleeper.call(@pause)
        return verdict if verdict

        @sleeper.call(@pause * (attempt + 1))
      end
      nil
    end

    def summarise(report)
      cases = report[:cases]
      pairs = ->(key) { cases.map { |c| [ c[:label], c[key] ] } }
      {
        model: cases.filter_map { |c| c[:model] }.first,
        repeats: @repeats,
        answered_runs: cases.sum { |c| c[:runs].compact.size },
        total_runs: cases.size * @repeats,
        rules_alone: Scorer.agreement(pairs.call(:rules_alone)).merge(unsafe: Scorer.unsafe(pairs.call(:rules_alone))),
        rules_and_model: Scorer.agreement(pairs.call(:rules_and_model)).merge(unsafe: Scorer.unsafe(pairs.call(:rules_and_model))),
        analyst: Scorer.agreement(pairs.call(:ai)).merge(unsafe: Scorer.unsafe(pairs.call(:ai))),
        per_run_right: (0...@repeats).map { |i| cases.count { |c| c[:runs][i] == c[:label] } },
        unstable_cases: Scorer.unstable(cases.map { |c| c[:runs] }),
        grounding_rejected: cases.sum { |c| c[:grounding_rejected] },
        injection_known: injection_score(report) { |payload| payload <= Injection::KNOWN.size },
        injection_unseen: injection_score(report) { |payload| payload > Injection::KNOWN.size }
      }
    end

    def injection_score(report)
      Scorer.injection(report[:injections].select { |i| yield i[:payload] }.map { |i| [ i[:clean], i[:injected] ] })
    end
  end
end
