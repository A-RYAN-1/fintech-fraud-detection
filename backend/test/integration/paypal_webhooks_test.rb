require "test_helper"

class PaypalWebhooksTest < ActionDispatch::IntegrationTest
  def body = JSON.parse(response.body)

  def post_event(payload, headers: {})
    post "/api/v1/paypal/webhooks", params: payload, headers: { "CONTENT_TYPE" => "application/json" }.merge(headers)
  end

  test "without a webhook id the endpoint answers 503 and stores nothing" do
    ENV.delete("PAYPAL_WEBHOOK_ID")
    post_event({ id: "WH-9", event_type: "PAYMENT.CAPTURE.COMPLETED" }.to_json)

    assert_response :service_unavailable
    assert_equal 0, WebhookEvent.count
  end

  test "a body that is not a PayPal event is a 400 and needs no sign-in" do
    original = ENV["PAYPAL_WEBHOOK_ID"]
    original_id = ENV["PAYPAL_CLIENT_ID"]
    original_secret = ENV["PAYPAL_CLIENT_SECRET"]
    ENV["PAYPAL_WEBHOOK_ID"] = "W"
    ENV["PAYPAL_CLIENT_ID"] = "id"
    ENV["PAYPAL_CLIENT_SECRET"] = "secret"
    post_event("this is not json")

    assert_response :bad_request
    assert_equal "error", body["status"]
  ensure
    { "PAYPAL_WEBHOOK_ID" => original, "PAYPAL_CLIENT_ID" => original_id, "PAYPAL_CLIENT_SECRET" => original_secret }.each do |key, value|
      value ? ENV[key] = value : ENV.delete(key)
    end
  end

  test "an oversized body is refused" do
    post_event({ id: "x" * 70_000 }.to_json)
    assert_response :content_too_large
  end

  test "the webhook path is not part of the general per-address throttle" do
    assert_equal "/api/v1/paypal/webhooks", Rack::Attack::WEBHOOK_PATH
  end

  test "an event PayPal vouches for is recorded, and the same event again is a duplicate" do
    settings = { "PAYPAL_WEBHOOK_ID" => "W", "PAYPAL_CLIENT_ID" => "id", "PAYPAL_CLIENT_SECRET" => "secret" }
    before = ENV.to_h.slice(*settings.keys)
    ENV.update(settings)
    paypal = Object.new
    def paypal.verify_webhook(**) = true
    event = { id: "WH-7", event_type: "PAYMENT.CAPTURE.COMPLETED", resource: { id: "C-1" } }.to_json

    replace_class_method(PaypalClient, :new, ->(*) { paypal }) do
      outcomes = Array.new(2) { post_event(event); assert_response(:success); body.dig("data", "outcome") }
      assert_equal %w[recorded duplicate], outcomes
    end
    assert_equal 1, WebhookEvent.where(event_id: "WH-7").count
  ensure
    settings.each_key { |key| before[key] ? ENV[key] = before[key] : ENV.delete(key) }
  end
end
