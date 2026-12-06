module Lantern
  module Auth
    # Lantern's only connection to WorkOS AuthKit: sign-in and sign-out, and
    # nothing else. Users are managed in WorkOS, not here.
    #
    # The signed-in session is a WorkOS "sealed session": the access token,
    # refresh token and user, encrypted with WORKOS_COOKIE_PASSWORD. The
    # controller stores that string in a cookie and passes it back in.
    #
    # Reads its settings from the environment (see .env, written per checkout):
    #   WORKOS_API_KEY          secret key of the WorkOS environment
    #   WORKOS_CLIENT_ID        client ID of the Lantern AuthKit application
    #   WORKOS_COOKIE_PASSWORD  at least 32 bytes; encrypts the session cookie
    #
    # Tests replace this class with test/support/fake_authkit.rb.
    class Authkit
      ENV_KEYS = %w[WORKOS_API_KEY WORKOS_CLIENT_ID WORKOS_COOKIE_PASSWORD].freeze

      # The signed-in user (a Hash with string keys such as "email" and
      # "first_name"). sealed_session is set only when the session was
      # refreshed, and must then replace the cookie.
      Result = Data.define(:user, :sealed_session)

      # WorkOS rejected the sign-in (an expired or reused code, say).
      class Error < StandardError; end

      # A setup problem rather than a failed sign-in, so it is not an Error:
      # it should surface as an exception, not as "please try again".
      class NotConfigured < StandardError
        def initialize(missing)
          super("WorkOS sign-in is not configured: set #{missing.join(", ")} in .env")
        end
      end

      def initialize(client: nil, env: ENV)
        @client = client
        @env = env
      end

      # The AuthKit hosted sign-in page. WorkOS sends the user back to
      # redirect_uri with ?code= and the same state.
      def authorization_url(redirect_uri:, state:)
        client.user_management.get_authorization_url(provider: "authkit", redirect_uri:, state:)
      end

      # Exchanges the code from the callback for a sealed session.
      def sign_in(code:)
        auth = client.user_management.authenticate_with_code(code:)
        client.session_manager.seal_session_from_auth_response(
          access_token: auth.access_token,
          refresh_token: auth.refresh_token,
          user: auth.user.to_h,
          cookie_password:
        )
      rescue WorkOS::Error => e
        raise Error, e.message
      end

      # The Result for a sealed session, refreshing it if its access token
      # has expired. nil if the session is missing, invalid or ended.
      def authenticate(sealed_session)
        return if sealed_session.blank?

        session = load(sealed_session)
        result = session.authenticate
        return Result.new(user: result.user, sealed_session: nil) if result.authenticated
        return unless result.reason == WorkOS::SessionManager::EXPIRED_JWT

        refreshed = session.refresh
        Result.new(user: refreshed.user, sealed_session: refreshed.sealed_session) if refreshed.authenticated
      rescue WorkOS::Error
        nil
      end

      # The WorkOS URL that ends the session and then sends the user to
      # return_to, which must be a Sign-out URI registered in WorkOS. nil if
      # the session can't be read, in which case there is nothing to end.
      def logout_url(sealed_session, return_to:)
        return if sealed_session.blank?

        load(sealed_session).get_logout_url(return_to:)
      rescue WorkOS::Error
        nil
      end

      private

      def load(sealed_session)
        client.session_manager.load(seal_data: sealed_session, cookie_password:)
      end

      def cookie_password = setting("WORKOS_COOKIE_PASSWORD")

      def client
        @client ||= begin
          missing = ENV_KEYS.select { |key| @env[key].blank? }
          raise NotConfigured, missing if missing.any?

          WorkOS::Client.new(api_key: setting("WORKOS_API_KEY"), client_id: setting("WORKOS_CLIENT_ID"))
        end
      end

      def setting(key)
        @env[key].presence || raise(NotConfigured, [ key ])
      end
    end
  end
end
