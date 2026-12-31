require "test_helper"

# The document and the router list the same endpoints. What each endpoint answers is checked in test_helper.rb.
class OpenapiRoutesTest < ActiveSupport::TestCase
  test "every API route is documented and every documented route exists" do
    routes = Rails.application.routes.routes.filter_map do |route|
      path = route.path.spec.to_s.delete_suffix("(.:format)")
      "#{route.verb} #{path.gsub(/:(\w+)/, '{\1}')}" if path.start_with?("/api/")
    end
    paths = YAML.load_file(Rails.root.join("public/openapi.yaml")).fetch("paths")
    documented = paths.flat_map { |path, methods| methods.keys.map { |verb| "#{verb.upcase} #{path}" } }

    assert_empty routes - documented, "routes missing from public/openapi.yaml"
    assert_empty documented - routes, "documented, but not a route"
  end
end
