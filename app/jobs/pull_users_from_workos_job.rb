# Copies every local user's email, first name and last name from WorkOS,
# so Lantern matches WorkOS after changes made there (in the WorkOS
# dashboard, say). An admin starts it with "Sync WorkOS" on /admin.
#
# Only users Lantern already has are updated; anyone else gets a row when
# they first sign in. A user WorkOS no longer has, or whose WorkOS email
# another local user already has, is skipped and logged, never deleted.
#
# If WorkOS is unavailable the whole job retries; users it already updated
# just get the same values again.
class PullUsersFromWorkosJob < ApplicationJob
  queue_as :default

  limits_concurrency to: 1, key: "pull_users_from_workos"

  retry_on Lantern::Auth::WorkosUsers::Unavailable, wait: :polynomially_longer, attempts: 10

  def perform
    User.find_each { |user| pull(user) }
  end

  private

  def pull(user)
    profile = workos_users.find(user.workos_id)
    user.update!(email: profile.email, first_name: profile.first_name, last_name: profile.last_name)
  rescue Lantern::Auth::WorkosUsers::NotFound
    Rails.logger.warn("Sync WorkOS: skipped user #{user.id}, WorkOS has no user #{user.workos_id}")
  rescue Lantern::Auth::WorkosUsers::Error, ActiveRecord::RecordInvalid => e
    Rails.logger.warn("Sync WorkOS: skipped user #{user.id}: #{e.message}")
  end
end
