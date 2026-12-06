require "test_helper"

module Lantern
  module Auth
    class AuthkitTest < ActiveSupport::TestCase
      ENV_VARS = {
        "WORKOS_API_KEY" => "sk_test_fake",
        "WORKOS_CLIENT_ID" => "client_fake",
        "WORKOS_COOKIE_PASSWORD" => "x" * 32
      }.freeze
      USER = { "email" => "sam@example.com" }.freeze

      # Just enough of WorkOS::Client for Authkit: user_management and
      # session_manager, each recording what it was asked.
      class FakeClient
        attr_reader :calls, :session

        def initialize(session: nil, authenticate_error: nil)
          @calls = []
          @session = session
          @authenticate_error = authenticate_error
        end

        def user_management = self
        def session_manager = self

        def get_authorization_url(**args)
          calls << [ :get_authorization_url, args ]
          "https://auth.example.test/authorize"
        end

        def authenticate_with_code(code:)
          raise @authenticate_error if @authenticate_error

          calls << [ :authenticate_with_code, code ]
          Struct.new(:access_token, :refresh_token, :user).new("at", "rt", Struct.new(:to_h).new(USER))
        end

        def seal_session_from_auth_response(**args)
          calls << [ :seal, args ]
          "sealed"
        end

        def load(seal_data:, cookie_password:)
          calls << [ :load, seal_data, cookie_password ]
          session
        end
      end

      # Stands in for WorkOS::Session.
      FakeSession = Struct.new(:auth, :refreshed, :logout, keyword_init: true) do
        def authenticate = auth
        def refresh = refreshed

        def get_logout_url(return_to:)
          raise WorkOS::Error.new(message: "no session") unless logout

          "#{logout}?return_to=#{return_to}"
        end
      end

      def auth_result(authenticated:, reason: nil)
        WorkOS::SessionManager::AuthError.new(authenticated:, reason:).tap do |result|
          result.define_singleton_method(:user) { USER }
        end
      end

      def authkit(client) = Authkit.new(client:, env: ENV_VARS)

      test "authorization_url asks AuthKit for its hosted sign-in page" do
        client = FakeClient.new
        url = authkit(client).authorization_url(redirect_uri: "http://localhost:3000/auth/callback", state: "abc")

        assert_equal "https://auth.example.test/authorize", url
        assert_equal [ :get_authorization_url, { provider: "authkit", redirect_uri: "http://localhost:3000/auth/callback", state: "abc" } ],
          client.calls.first
      end

      test "sign_in exchanges the code and seals the tokens and user with the cookie password" do
        client = FakeClient.new

        assert_equal "sealed", authkit(client).sign_in(code: "the-code")
        assert_equal [ :authenticate_with_code, "the-code" ], client.calls.first
        assert_equal({ access_token: "at", refresh_token: "rt", user: USER, cookie_password: "x" * 32 }, client.calls.last.last)
      end

      test "sign_in turns a WorkOS error into Authkit::Error" do
        client = FakeClient.new(authenticate_error: WorkOS::AuthenticationError.new(message: "invalid_grant"))

        error = assert_raises(Authkit::Error) { authkit(client).sign_in(code: "used") }
        assert_equal "invalid_grant", error.message
      end

      test "authenticate returns the user of a valid session" do
        client = FakeClient.new(session: FakeSession.new(auth: auth_result(authenticated: true)))

        assert_equal Authkit::Result.new(user: USER, sealed_session: nil), authkit(client).authenticate("sealed")
      end

      test "authenticate refreshes an expired session and returns the new seal" do
        refreshed = WorkOS::SessionManager::RefreshSuccess.new(authenticated: true, user: USER, sealed_session: "resealed")
        expired = auth_result(authenticated: false, reason: WorkOS::SessionManager::EXPIRED_JWT)
        client = FakeClient.new(session: FakeSession.new(auth: expired, refreshed:))

        assert_equal Authkit::Result.new(user: USER, sealed_session: "resealed"), authkit(client).authenticate("sealed")
      end

      test "authenticate returns nil when the refresh fails" do
        refreshed = WorkOS::SessionManager::RefreshError.new(authenticated: false, reason: "invalid_grant")
        expired = auth_result(authenticated: false, reason: WorkOS::SessionManager::EXPIRED_JWT)
        client = FakeClient.new(session: FakeSession.new(auth: expired, refreshed:))

        assert_nil authkit(client).authenticate("sealed")
      end

      test "authenticate returns nil for a cookie that can't be unsealed" do
        invalid = auth_result(authenticated: false, reason: WorkOS::SessionManager::INVALID_SESSION_COOKIE)
        client = FakeClient.new(session: FakeSession.new(auth: invalid))

        assert_nil authkit(client).authenticate("garbage")
      end

      test "authenticate returns nil without a cookie, even when WorkOS isn't configured" do
        assert_nil Authkit.new(env: {}).authenticate(nil)
        assert_nil Authkit.new(env: {}).authenticate("")
      end

      test "logout_url asks WorkOS to end the session and return to the given page" do
        client = FakeClient.new(session: FakeSession.new(logout: "https://auth.example.test/logout"))

        assert_equal "https://auth.example.test/logout?return_to=http://localhost:3000/",
          authkit(client).logout_url("sealed", return_to: "http://localhost:3000/")
      end

      test "logout_url is nil when the session can't be read" do
        client = FakeClient.new(session: FakeSession.new(logout: nil))

        assert_nil authkit(client).logout_url("sealed", return_to: "http://localhost:3000/")
      end

      test "a missing setting raises NotConfigured naming it" do
        error = assert_raises(Authkit::NotConfigured) do
          Authkit.new(env: ENV_VARS.except("WORKOS_API_KEY")).authorization_url(redirect_uri: "x", state: "y")
        end
        assert_match "WORKOS_API_KEY", error.message
      end
    end
  end
end
