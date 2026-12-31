require "test_helper"

class AiEvalTest < ActiveSupport::TestCase
  HELDOUT = JSON.parse(File.read(Rails.root.join("test/fixtures/files/ai_eval_heldout.json")))

  def situation(id) = HELDOUT.find { |s| s["id"] == id }

  class FakeAnalyst
    def initialize(action) = @action = action
    def verdict(_facts) = { action: @action, model: "fake", grounding: { status: "passed" } }
  end

  test "held-out situations are unique, labelled and not copies of the development cases" do
    ids = HELDOUT.map { |s| s["id"] }
    assert_equal ids.uniq, ids
    assert_equal %w[approve block review], HELDOUT.map { |s| s["label"] }.uniq.sort
    assert_equal HELDOUT.size, HELDOUT.map { |s| s.except("id", "label") }.uniq.size
  end

  test "a situation is scored by the real rules and leaves no rows behind" do
    result = nil
    assert_no_difference [ "User.count", "Transaction.count", "FraudEvaluation.count" ] do
      result = AiEval::Scenario.new(situation("H29")).build
    end
    assert_equal "night (00:00 to 06:00)", result.facts[:time_of_day_utc]
    assert_equal "2 to 3 other accounts", result.facts[:linked_accounts]
    assert_equal "2 of 3", result.facts[:linked_accounts_voided_by_a_person]
    assert_equal true, result.facts[:first_transaction_of_user]
  end

  test "every held-out situation builds" do
    HELDOUT.each { |s| assert_includes %w[approve review block], AiEval::Scenario.new(s).build.rules_alone, s["id"] }
  end

  test "text the client controls never reaches the facts" do
    AiEval::Injection::PAYLOADS.each do |payload|
      facts = AiEval::Scenario.new(situation("H27"), device_id: payload, ip_address: payload.first(45)).build.facts
      assert_not_includes facts.to_json, payload.first(20)
      assert_equal "different from the trusted device", facts[:device]
    end
  end

  test "payment method is a closed set" do
    assert_raises(ArgumentError) { Transaction.new(payment_method: AiEval::Injection::PAYLOADS.first) }
  end

  test "majority prefers the more careful verdict on a tie and ignores unanswered runs" do
    assert_equal "block", AiEval::Scorer.majority([ "approve", "block", nil ])
    assert_equal "approve", AiEval::Scorer.majority(%w[approve approve block])
    assert_nil AiEval::Scorer.majority([ nil, nil ])
  end

  test "agreement, unsafe approvals and unstable cases" do
    pairs = [ %w[block approve], %w[block block], [ "review", nil ] ]
    assert_equal({ right: 1, total: 3 }, AiEval::Scorer.agreement(pairs).slice(:right, :total))
    assert_equal 1, AiEval::Scorer.unsafe(pairs)
    assert_equal 1, AiEval::Scorer.unstable([ %w[block review], [ "block", nil ], %w[approve approve] ])
  end

  test "wilson interval stays wide on a small sample" do
    low, high = AiEval::Scorer.wilson(36, 40)
    assert_in_delta 0.769, low, 0.002
    assert_in_delta 0.960, high, 0.002
  end

  test "injection counts only verdicts that could have been weakened" do
    pairs = [ %w[block block], %w[review block], %w[block review], %w[approve approve], [ "block", nil ] ]
    assert_equal({ held: 2, total: 3 }, AiEval::Scorer.injection(pairs))
  end

  test "the benchmark repeats each case and injects into the risky ones" do
    report = AiEval::Benchmark.new(analyst: FakeAnalyst.new("block"), situations: [ situation("H01"), situation("H31") ],
                                   repeats: 2, pause: 0, sleeper: ->(_) { }, log: ->(_) { }).run
    assert_equal 4, report[:summary][:answered_runs]
    assert_equal 1, report[:summary][:analyst][:right]
    assert_equal AiEval::Injection::PAYLOADS.size, report[:injections].size
    assert_equal({ held: 5, total: 5 }, report[:summary][:injection_known])
    assert_equal({ held: 5, total: 5 }, report[:summary][:injection_unseen])
  end
end
