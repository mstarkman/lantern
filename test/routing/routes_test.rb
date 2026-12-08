require "test_helper"

# Guards the RESTful-routes rule in app/controllers/CLAUDE.md: every route the
# app defines must point at an action its controller really has, so each
# resource lists its actions with `only:`.
class RoutesTest < ActiveSupport::TestCase
  FRAMEWORK_PREFIXES = %w[ rails/ active_storage/ action_mailbox/ ].freeze

  test "every app route points at an action its controller has" do
    missing = Rails.application.routes.routes.filter_map do |route|
      controller, action = route.defaults.values_at(:controller, :action)
      next if controller.nil? || controller.start_with?(*FRAMEWORK_PREFIXES)

      klass = "#{controller.camelize}Controller".constantize
      "#{route.verb} #{route.path.spec} -> #{controller}##{action}" unless klass.action_methods.include?(action)
    end

    assert_empty missing, "Routes with no matching action (add `only:` to the resource):\n#{missing.join("\n")}"
  end
end
