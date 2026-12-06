require "test_helper"

class UserTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  PROFILE = {
    "id" => "user_new", "email" => "New@Example.com ", "first_name" => "Nia", "last_name" => "Okafor"
  }.freeze

  test "for_workos_profile creates a user from a profile it hasn't seen" do
    user = assert_difference("User.count") { User.for_workos_profile(PROFILE) }

    assert_equal "user_new", user.workos_id
    assert_equal "new@example.com", user.email
    assert_equal "Nia", user.first_name
    assert_equal "Okafor", user.last_name
    assert_not user.admin?
  end

  test "for_workos_profile returns an existing user without changing it" do
    sam = users(:sam)
    profile = { "id" => sam.workos_id, "email" => "other@example.com", "first_name" => "Other" }

    assert_no_difference("User.count") do
      assert_equal sam, User.for_workos_profile(profile)
    end
    assert_equal "sam@example.com", sam.reload.email
    assert_equal "Sam", sam.first_name
  end

  test "for_workos_profile accepts a profile with no names" do
    user = User.for_workos_profile(PROFILE.except("first_name", "last_name"))

    assert_nil user.first_name
    assert_equal "", user.full_name
  end

  test "email must be present and unique, ignoring case" do
    user = User.new(workos_id: "user_dup", email: "SAM@example.com")

    assert_not user.valid?
    assert_includes user.errors[:email], "has already been taken"
    assert_not User.new(workos_id: "user_blank", email: " ").valid?
  end

  test "full_name joins the names that are present" do
    assert_equal "Sam Rivera", users(:sam).full_name
    assert_equal "Sam", User.new(first_name: "Sam").full_name
  end

  test "email must look like an email address" do
    sam = users(:sam)
    sam.email = "sam-at-example"

    assert_not sam.valid?
    assert_includes sam.errors[:email], "is invalid"
  end

  test "update_profile saves the fields and queues a push to WorkOS" do
    sam = users(:sam)

    assert_enqueued_with(job: PushUserToWorkosJob, args: [ sam ]) do
      assert sam.update_profile("first_name" => "Samantha", "admin" => true)
    end
    assert_equal "Samantha", sam.reload.first_name
    assert_not sam.admin?
  end

  test "update_profile needs both names" do
    sam = users(:sam)

    assert_no_enqueued_jobs { assert_not sam.update_profile("last_name" => " ") }
    assert_includes sam.errors[:last_name], "can't be blank"
  end
end
