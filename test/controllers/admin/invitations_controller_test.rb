require "test_helper"

class Admin::InvitationsControllerTest < ActionDispatch::IntegrationTest
  test "the old invitations page is gone" do
    sign_in_as users(:admin)
    get "/admin/invitations"
    assert_response :not_found
  end

  test "signed-out visitors can't invite" do
    assert_no_difference("User.count") { post admin_invitations_path, params: { email_address: "x@example.com" } }
    assert_redirected_to new_session_path
  end

  test "non-admins get 404 and nothing is created" do
    sign_in_as users(:member)
    assert_no_difference("User.count") { post admin_invitations_path, params: { email_address: "x@example.com" } }
    assert_response :not_found
    assert_enqueued_emails 0
  end

  test "inviting a new address sends the email" do
    sign_in_as users(:admin)
    assert_difference("User.count") { post admin_invitations_path, params: { email_address: "new@example.com" } }
    assert_redirected_to admin_users_path
    assert_enqueued_emails 1
    follow_redirect!
    assert_select "#flash-success[data-variant=success]", "Invitation sent to new@example.com"
  end

  test "inviting an active user re-renders with an error" do
    sign_in_as users(:admin)
    post admin_invitations_path, params: { email_address: "member@markstarkman.com" }
    assert_response :unprocessable_content
    assert_select "head title", "Manage users · Lantern"
    assert_select "[data-ruby-ui--form-field-target=error]", /already has an account/
  end
end
