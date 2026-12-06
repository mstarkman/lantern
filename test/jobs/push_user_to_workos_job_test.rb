require "test_helper"

class PushUserToWorkosJobTest < ActiveJob::TestCase
  def workos = ApplicationJob.workos_users_override

  test "sends the user's current email and names to WorkOS" do
    sam = users(:sam)
    sam.update!(email: "sam.rivera@example.com", first_name: "Samantha")

    PushUserToWorkosJob.perform_now(sam)

    assert_equal [ { id: "user_sam", email: "sam.rivera@example.com", first_name: "Samantha", last_name: "Rivera" } ],
      workos.updates
  end

  test "retries later when WorkOS is unavailable" do
    workos.fail_next(Lantern::Auth::WorkosUsers::Unavailable.new("timeout"))

    assert_enqueued_with(job: PushUserToWorkosJob, args: [ users(:sam) ]) do
      PushUserToWorkosJob.perform_now(users(:sam))
    end
    assert_empty workos.updates
  end

  test "fails, without retrying, when WorkOS refuses the change" do
    workos.fail_next(Lantern::Auth::WorkosUsers::Error.new("email already taken"))

    assert_no_enqueued_jobs do
      assert_raises(Lantern::Auth::WorkosUsers::Error) { PushUserToWorkosJob.perform_now(users(:sam)) }
    end
  end
end
