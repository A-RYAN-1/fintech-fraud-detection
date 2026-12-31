require "active_support/testing/time_helpers"

module AiEval
  # Turns a raw held-out situation (amount, history, device, velocity, linked accounts) into the facts and decisions
  # production would compute for it: real records, the real rules, the real risk model and the real facts builder.
  # Everything is rolled back, so it leaves no rows behind.
  class Scenario
    include ActiveSupport::Testing::TimeHelpers

    DAY_HOUR = 12
    NIGHT_HOUR = 2
    HOME_IP = "10.0.0.1".freeze
    NEW_IP = "10.0.0.2".freeze
    TRUSTED_DEVICE = "eval-trusted".freeze
    OTHER_DEVICE = "eval-other".freeze
    HISTORY_ROWS = 3

    Result = Struct.new(:facts, :rules_alone, keyword_init: true)

    # overrides lets a test put hostile text in the client-supplied fields.
    def initialize(situation, device_id: nil, ip_address: nil)
      @situation = situation
      @device_id = device_id || (situation["device"] == "different" ? OTHER_DEVICE : TRUSTED_DEVICE)
      @ip_address = ip_address || (situation["new_ip"] ? NEW_IP : HOME_IP)
    end

    def build
      result = nil
      ActiveRecord::Base.transaction(requires_new: true) do
        travel_to(moment) { result = evaluate }
        raise ActiveRecord::Rollback
      end
      result
    end

    private

    def moment
      hour = @situation["night"] ? NIGHT_HOUR : DAY_HOUR
      Time.now.utc.yesterday.change(hour: hour, min: 30)
    end

    def evaluate
      user = make_user("subject")
      stats = history_for(user)
      payment = current_payment(user)
      link_accounts
      RiskRuleConfig.reset_cache!

      rules = RiskRulesProcessor.new(payment, user, stats).process
      scored = TransactionRiskEvaluator.new(payment).add_ml_score(rules, stats)
      Result.new(facts: AiFactsBuilder.new(payment, user, stats, scored).facts,
                 rules_alone: AiAnalyst::STATUS_TO_ACTION.fetch(rules[:status]))
    end

    def make_user(name)
      User.create!(email: "eval-#{name}-#{SecureRandom.hex(4)}@eval.test", first_name: "Eval", last_name: name,
                   password: SecureRandom.hex(16))
    end

    def history_for(user)
      count = @situation.dig("history", "count")
      average = @situation.dig("history", "average")
      user.devices.create!(device_id: TRUSTED_DEVICE, first_seen_at: 90.days.ago) unless @situation["device"] == "none"
      [ count, HISTORY_ROWS ].min.times { pay(user, amount: average, at: 40.days.ago) }
      @situation.dig("recent", "earlier_this_hour").times { pay(user, amount: average.nonzero? || 1, at: 20.minutes.ago) }
      @situation.dig("recent", "last_minute").times { pay(user, amount: average.nonzero? || 1, at: 20.seconds.ago) }
      UserTransactionStat.create!(user: user, total_txns: count, avg_amount: average, total_amount: count * average)
    end

    def current_payment(user)
      pay(user, amount: @situation["amount"], at: Time.current, device_id: @device_id, ip_address: @ip_address,
                payment_method: @situation["payment_method"])
    end

    def link_accounts
      voided = @situation.dig("linked", "voided")
      @situation.dig("linked", "accounts").times do |index|
        payment = pay(make_user("linked#{index}"), amount: 10, at: 2.days.ago, device_id: @device_id)
        FraudEvaluation.create!(transaction_id: payment.id, risk_score: 0, human_label: "block") if index < voided
      end
    end

    def pay(user, amount:, at:, device_id: TRUSTED_DEVICE, ip_address: HOME_IP, payment_method: "card")
      user.transactions.create!(amount: amount, device_id: device_id, ip_address: ip_address,
                                payment_method: payment_method, created_at: at)
    end
  end
end
