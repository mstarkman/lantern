require "test_helper"

class Admin::Invitations::ResendsControllerTest < ActionDispatch::IntegrationTest
  test "signed-out visitors are sent to sign in" do
    post admin_invitation_resend_path(users(:invitee))
    assert_redirected_to new_session_path
    assert_enqueued_emails 0
  end

  test "non-admins get 404 and nothing is sent" do
    sign_in_as users(:member)
    post admin_invitation_resend_path(users(:invitee))
    assert_response :not_found
    assert_enqueued_emails 0
  end

  test "resend sends a fresh link" do
    sign_in_as users(:admin)
    post admin_invitation_resend_path(users(:invitee))
    assert_redirected_to admin_users_path
    assert_enqueued_emails 1
  end

  test "resend for an active user redirects with a warning" do
    sign_in_as users(:admin)
    post admin_invitation_resend_path(users(:member))
    assert_redirected_to admin_users_path
    assert_enqueued_emails 0
    follow_redirect!
    assert_select "#flash-warning[data-variant=warning]", /already accepted/
  end
end
