require "test_helper"

class Admin::InvitationsControllerTest < ActionDispatch::IntegrationTest
  test "signed-out visitors are sent to sign in" do
    get admin_invitations_path
    assert_redirected_to new_session_path
  end

  test "non-admins get 404 for every action and nothing is created" do
    sign_in_as users(:member)
    get admin_invitations_path
    assert_response :not_found
    assert_no_difference("User.count") { post admin_invitations_path, params: { email_address: "x@example.com" } }
    assert_response :not_found
    post resend_admin_invitation_path(users(:invitee))
    assert_response :not_found
    assert_enqueued_emails 0
  end

  test "admins see every user with their status" do
    sign_in_as users(:admin)
    get admin_invitations_path
    assert_response :success
    assert_select "head title", "Invite people · Lantern"
    assert_select "td", "invitee@example.com"
    assert_select "td", "Invited"
    assert_select "form[action='#{resend_admin_invitation_path(users(:invitee))}']"
    assert_select "form[action='#{resend_admin_invitation_path(users(:member))}']", 0
  end

  test "inviting a new address sends the email" do
    sign_in_as users(:admin)
    assert_difference("User.count") { post admin_invitations_path, params: { email_address: "new@example.com" } }
    assert_redirected_to admin_invitations_path
    assert_enqueued_emails 1
    follow_redirect!
    assert_select "[data-flash=notice]", "Invitation sent to new@example.com"
  end

  test "inviting an active user re-renders with an error" do
    sign_in_as users(:admin)
    post admin_invitations_path, params: { email_address: "member@markstarkman.com" }
    assert_response :unprocessable_content
    assert_select "[data-ruby-ui--form-field-target=error]", /already has an account/
  end

  test "resend sends a fresh link" do
    sign_in_as users(:admin)
    post resend_admin_invitation_path(users(:invitee))
    assert_redirected_to admin_invitations_path
    assert_enqueued_emails 1
  end

  test "signing in returns to the admin page that asked for it" do
    get admin_invitations_path
    post session_path, params: { email_address: "me@markstarkman.com", password: "Foobarbaz!12" }
    assert_redirected_to admin_invitations_url
  end

  test "resend for an active user redirects with an alert" do
    sign_in_as users(:admin)
    post resend_admin_invitation_path(users(:member))
    assert_redirected_to admin_invitations_path
    follow_redirect!
    assert_select "[data-flash=alert]", /already accepted/
  end
end
