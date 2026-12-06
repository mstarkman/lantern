# Sends a user's email, first name and last name to WorkOS, so WorkOS
# matches Lantern after the user changes them on the settings page.
#
# It sends the values the user has when the job runs, not when it was
# queued, so running it twice (or out of order) still ends with WorkOS
# holding the latest values. Solid Queue runs one at a time per user.
#
# If WorkOS is unavailable the job retries with growing waits. If WorkOS
# refuses the change (an email another WorkOS user has, say), the job fails
# and stays in Solid Queue's failed jobs, and an admin's "Sync WorkOS"
# brings Lantern back in line with WorkOS.
class PushUserToWorkosJob < ApplicationJob
  queue_as :default

  limits_concurrency to: 1, key: ->(user) { user }

  retry_on Lantern::Auth::WorkosUsers::Unavailable, wait: :polynomially_longer, attempts: 10
  discard_on ActiveJob::DeserializationError # the user was deleted

  def perform(user)
    workos_users.update(user.workos_id, email: user.email, first_name: user.first_name, last_name: user.last_name)
  rescue Lantern::Auth::WorkosUsers::Error => e
    Rails.logger.error("WorkOS refused the profile change for user #{user.id}: #{e.message}")
    raise
  end
end
