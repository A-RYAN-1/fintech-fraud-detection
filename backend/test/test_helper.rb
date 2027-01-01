ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "openapi_first"

# Every request the integration tests make is checked against public/openapi.yaml: an endpoint, query parameter,
# status or response field that is missing there fails the test that met it.
OpenapiFirst::Test.setup do |test|
  outside = ->(request) { !request.path.start_with?("/api/") }

  # Rails reads form bodies like JSON and most tests post forms, but the document offers only JSON. A content type it
  # does not know would skip the response check, so the tests use a copy that names the type they send.
  document = YAML.load_file(Rails.root.join("public/openapi.yaml"))
  document["paths"].except("/api/v1/paypal/webhooks").each_value do |operations|
    operations.each_value do |operation|
      content = operation.is_a?(Hash) && operation.dig("requestBody", "content")
      content["application/x-www-form-urlencoded"] = content.delete("application/json") if content
    end
  end

  test.register(OpenapiFirst.parse(document))
  test.observe(Rails.application)
  test.ignored_unknown_status = []
  test.ignore_request_error { |request| outside.call(request) }
  test.ignore_response_error { |_response, request| outside.call(request) }
  test.skip_response_coverage { |response| !response.status.to_s.start_with?("2") }
  test.coverage_reporter = OpenapiFirst::Test::Coverage::TerminalReporter
  test.report_coverage = :warn
end

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # The analyst guard is process-wide state; every test starts with a closed circuit and a full bucket.
    setup { AnalystGuard.reset! }

    # Add more helper methods to be used by all tests here...

    # minitest 6 no longer ships minitest/mock: swap a class method for the block, then put it back.
    def replace_class_method(klass, name, callable)
      original = klass.method(name)
      klass.singleton_class.send(:define_method, name) { |*args, **kwargs, &blk| callable.call(*args, **kwargs, &blk) }
      yield
    ensure
      klass.singleton_class.send(:define_method, name, original)
    end
  end
end
