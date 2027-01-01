require "test_helper"

class TransactionFeedbackTest < ActionDispatch::IntegrationTest
  setup do
    @payment = users(:one).transactions.create!(amount: 50, payment_method: "wallet", device_id: "d", status: "FLAGGED", paypal_status: "HELD")
    @evaluation = FraudEvaluation.create!(financial_transaction: @payment, risk_score: 40, ml_score: 0.0)
  end

  def login(user)
    post api_v1_auth_login_url, params: { email: user.email, password: "password123" }
  end

  def send_feedback
    post "/api/v1/transactions/#{@payment.id}/feedback", params: { feedback: { is_accurate: false, user_feedback: "That was me" } }
  end

  test "requires login" do
    send_feedback
    assert_response :unauthorized
  end

  test "the owner says once whether the decision was right, and it is audited" do
    login(users(:one))
    assert_difference("AuditLog.where(event_type: 'FRAUD_FEEDBACK_SUBMITTED').count", 1) { send_feedback }
    assert_response :success
    assert_equal [ false, "That was me" ], @evaluation.reload.values_at(:is_accurate, :user_feedback)

    assert_no_difference("AuditLog.count") { send_feedback }
    assert_response :unprocessable_entity
  end

  test "someone else's payment is not found" do
    login(users(:reviewer))
    send_feedback
    assert_response :not_found
    assert_nil @evaluation.reload.is_accurate
  end
end
