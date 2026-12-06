ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "support/fake_authkit"

# Controllers sign users in through FakeAuthkit, never WorkOS.
ApplicationController.authkit_override = FakeAuthkit.new

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

module ActionDispatch
  class IntegrationTest
    # Signs in as FakeAuthkit's user by going through the real sign-in
    # routes: /auth/login, then the callback FakeAuthkit redirects to.
    def sign_in
      get sign_in_url
      follow_redirect!
      follow_redirect!
    end
  end
end
