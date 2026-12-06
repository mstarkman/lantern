module Lantern
  module Auth
    # Reads and writes user profiles in WorkOS User Management, for keeping
    # the local users table in step with WorkOS: PushUserToWorkosJob sends
    # Lantern's changes up, and an admin's "Sync WorkOS" pulls WorkOS's down.
    # Sign-in and sign-out stay in Authkit.
    #
    # Reads WORKOS_API_KEY and WORKOS_CLIENT_ID from the environment (.env).
    #
    # Tests replace this class with a fake (see test/support/fake_workos_users.rb).
    class WorkosUsers
      ENV_KEYS = %w[WORKOS_API_KEY WORKOS_CLIENT_ID].freeze

      # The profile fields Lantern keeps locally.
      Profile = Data.define(:id, :email, :first_name, :last_name)

      # WorkOS refused the request, and asking again won't change that (an
      # email address another user already has, say).
      class Error < StandardError; end

      # There is no WorkOS user with that ID.
      class NotFound < Error; end

      # WorkOS couldn't be reached, was rate limiting, or failed on its side.
      # Worth retrying later.
      class Unavailable < StandardError; end

      def initialize(client: nil, env: ENV)
        @client = client
        @env = env
      end

      def find(workos_id)
        profile(call { client.user_management.get_user(id: workos_id) })
      end

      # Sets the user's email and names in WorkOS to these values. Both names
      # must be present: WorkOS leaves a field unchanged when it is left out,
      # so a blank name couldn't be cleared there.
      def update(workos_id, email:, first_name:, last_name:)
        profile(call { client.user_management.update_user(id: workos_id, email:, first_name:, last_name:) })
      end

      private

      def call
        yield
      rescue WorkOS::NotFoundError => e
        raise NotFound, e.message
      rescue WorkOS::APIConnectionError, WorkOS::RateLimitExceededError => e
        raise Unavailable, e.message
      rescue WorkOS::APIError => e
        raise Unavailable, e.message if e.http_status.to_i >= 500

        raise Error, e.message
      end

      def profile(user)
        Profile.new(id: user.id, email: user.email, first_name: user.first_name, last_name: user.last_name)
      end

      def client
        @client ||= begin
          missing = ENV_KEYS.select { |key| @env[key].blank? }
          raise Authkit::NotConfigured, missing if missing.any?

          WorkOS::Client.new(api_key: @env["WORKOS_API_KEY"], client_id: @env["WORKOS_CLIENT_ID"])
        end
      end
    end
  end
end
