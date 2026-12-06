# Stands in for Lantern::Auth::WorkosUsers in tests, so jobs never call
# WorkOS. test_helper.rb installs a fresh one before every test as
# ApplicationJob.workos_users_override; read it back with
# ApplicationJob.workos_users_override.
#
# It starts with FakeAuthkit's user Sam. Set a profile with #put, make a call
# fail with #fail_next, and see what was sent in #updates.
class FakeWorkosUsers
  attr_reader :updates

  def initialize
    @profiles = {}
    @updates = []
    @failures = []
    put(id: "user_sam", email: "sam@example.com", first_name: "Sam", last_name: "Rivera")
  end

  def put(**fields)
    @profiles[fields.fetch(:id)] = Lantern::Auth::WorkosUsers::Profile.new(**fields)
  end

  def delete(workos_id) = @profiles.delete(workos_id)

  # The next call raises error instead of answering.
  def fail_next(error) = @failures << error

  def find(workos_id)
    raise @failures.shift if @failures.any?

    @profiles.fetch(workos_id) { raise Lantern::Auth::WorkosUsers::NotFound, "user not found" }
  end

  def update(workos_id, email:, first_name:, last_name:)
    find(workos_id)
    @updates << { id: workos_id, email:, first_name:, last_name: }
    put(id: workos_id, email:, first_name:, last_name:)
  end
end
