require "test_helper"

class AdminControllerTest < ActionDispatch::IntegrationTest
  def sign_in_as_admin
    users(:sam).update!(admin: true)
    sign_in
  end

  test "the admin page sends a signed-out visitor to sign in" do
    get admin_url
    assert_redirected_to sign_in_path

    assert_no_enqueued_jobs { post admin_workos_sync_url }
    assert_redirected_to sign_in_path
  end

  test "the admin page is not found for a user who isn't an admin" do
    sign_in

    get admin_url
    assert_response :not_found

    assert_no_enqueued_jobs { post admin_workos_sync_url }
    assert_response :not_found
  end

  test "non-admins see no admin link" do
    sign_in
    get home_url

    assert_select "header a[href='#{admin_path}']", count: 0
  end

  test "an admin sees the admin link and the Sync WorkOS button" do
    sign_in_as_admin
    get admin_url

    assert_response :success
    assert_select "title", "Admin · Lantern"
    assert_select "header a[href='#{admin_path}']", "Admin"
    assert_select "form[action='#{admin_workos_sync_path}'][method=post] button", "Sync WorkOS"
  end

  test "Sync WorkOS queues the pull from WorkOS" do
    sign_in_as_admin

    assert_enqueued_with(job: PullUsersFromWorkosJob) { post admin_workos_sync_url }
    assert_redirected_to admin_path
    follow_redirect!
    assert_select "[data-flash=notice]", /Syncing users from WorkOS/
  end
end
