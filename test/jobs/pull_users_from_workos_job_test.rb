require "test_helper"

class PullUsersFromWorkosJobTest < ActiveJob::TestCase
  def workos = ApplicationJob.workos_users_override

  setup { workos.put(id: "user_alex", email: "alex@example.com", first_name: "Alex", last_name: "Chen") }

  test "copies each user's email and names from WorkOS" do
    workos.put(id: "user_sam", email: "SAM.R@example.com", first_name: "Samantha", last_name: nil)

    PullUsersFromWorkosJob.perform_now

    sam = users(:sam).reload
    assert_equal [ "sam.r@example.com", "Samantha", nil ], [ sam.email, sam.first_name, sam.last_name ]
    assert_equal "Alex", users(:alex).reload.first_name
    assert_empty workos.updates, "pulling never writes to WorkOS"
  end

  test "keeps, and skips, a user WorkOS doesn't have" do
    workos.delete("user_alex")
    workos.put(id: "user_sam", email: "sam@example.com", first_name: "Sammy", last_name: "Rivera")

    assert_no_difference("User.count") { PullUsersFromWorkosJob.perform_now }
    assert_equal "Sammy", users(:sam).reload.first_name
    assert_equal "Alex", users(:alex).reload.first_name
  end

  test "skips a user whose WorkOS email another local user has" do
    workos.put(id: "user_sam", email: "alex@example.com", first_name: "Sam", last_name: "Rivera")

    PullUsersFromWorkosJob.perform_now

    assert_equal "sam@example.com", users(:sam).reload.email
  end

  test "retries later when WorkOS is unavailable" do
    workos.fail_next(Lantern::Auth::WorkosUsers::Unavailable.new("timeout"))

    assert_enqueued_with(job: PullUsersFromWorkosJob) { PullUsersFromWorkosJob.perform_now }
  end
end
