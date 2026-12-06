require "test_helper"

module Lantern
  module Auth
    class WorkosUsersTest < ActiveSupport::TestCase
      ENV_VARS = { "WORKOS_API_KEY" => "sk_test_fake", "WORKOS_CLIENT_ID" => "client_fake" }.freeze
      USER = { "id" => "user_sam", "email" => "sam@example.com", "first_name" => "Sam", "last_name" => "Rivera" }.freeze

      # Just enough of WorkOS::Client for WorkosUsers: user_management's
      # get_user and update_user, recording calls or raising a given error.
      class FakeClient
        attr_reader :calls

        def initialize(error: nil)
          @calls = []
          @error = error
        end

        def user_management = self

        def get_user(id:)
          answer([ :get_user, { id: } ], USER)
        end

        def update_user(**args)
          answer([ :update_user, args ], USER.merge(args.transform_keys(&:to_s)))
        end

        private

        def answer(call, fields)
          raise @error if @error

          calls << call
          WorkOS::User.new(fields.to_json)
        end
      end

      def users(client) = WorkosUsers.new(client:, env: ENV_VARS)

      def error(klass, status) = klass.new(message: "nope", http_status: status)

      test "find returns the WorkOS user's profile" do
        client = FakeClient.new

        assert_equal WorkosUsers::Profile.new(id: "user_sam", email: "sam@example.com", first_name: "Sam", last_name: "Rivera"),
          users(client).find("user_sam")
        assert_equal [ [ :get_user, { id: "user_sam" } ] ], client.calls
      end

      test "update sends the email and both names and returns the new profile" do
        client = FakeClient.new

        profile = users(client).update("user_sam", email: "s@example.com", first_name: "Sammy", last_name: "R")

        assert_equal [ :update_user, { id: "user_sam", email: "s@example.com", first_name: "Sammy", last_name: "R" } ], client.calls.last
        assert_equal "Sammy", profile.first_name
      end

      test "a missing user raises NotFound" do
        assert_raises(WorkosUsers::NotFound) { users(FakeClient.new(error: error(WorkOS::NotFoundError, 404))).find("user_x") }
      end

      test "a refused change raises Error" do
        [ error(WorkOS::UnprocessableEntityError, 422), error(WorkOS::InvalidRequestError, 400) ].each do |refusal|
          assert_raises(WorkosUsers::Error) do
            users(FakeClient.new(error: refusal)).update("user_sam", email: "taken@example.com", first_name: "S", last_name: "R")
          end
        end
      end

      test "network trouble, rate limits and WorkOS server errors raise Unavailable" do
        [
          WorkOS::APIConnectionError.new(message: "timeout"),
          error(WorkOS::RateLimitExceededError, 429),
          error(WorkOS::APIError, 503)
        ].each do |trouble|
          assert_raises(WorkosUsers::Unavailable) { users(FakeClient.new(error: trouble)).find("user_sam") }
        end
      end

      test "a missing setting raises Authkit::NotConfigured naming it" do
        error = assert_raises(Authkit::NotConfigured) { WorkosUsers.new(env: {}).find("user_sam") }
        assert_match "WORKOS_API_KEY", error.message
      end
    end
  end
end
