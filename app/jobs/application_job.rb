class ApplicationJob < ActiveJob::Base
  # Automatically retry jobs that encountered a deadlock
  # retry_on ActiveRecord::Deadlocked

  # Most jobs are safe to ignore if the underlying records are no longer available
  # discard_on ActiveJob::DeserializationError

  # The Lantern::Auth::WorkosUsers jobs use to read and write WorkOS
  # profiles. Tests swap in a fake (test/support/fake_workos_users.rb).
  class_attribute :workos_users_override, instance_writer: false

  private

  def workos_users
    @workos_users ||= workos_users_override || Lantern::Auth::WorkosUsers.new
  end
end
