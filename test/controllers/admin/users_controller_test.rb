require "test_helper"

class Admin::UsersControllerTest < ActionDispatch::IntegrationTest
  test "signed-out visitors are sent to sign in" do
    get admin_users_path
    assert_redirected_to new_session_path
  end

  test "non-admins get 404" do
    sign_in_as users(:member)
    get admin_users_path
    assert_response :not_found
  end

  test "admins see every user with their name, email, role and status" do
    sign_in_as users(:admin)
    get admin_users_path

    assert_response :success
    assert_select "head title", "Manage users · Lantern"
    assert_select "td", "Morgan Member"
    assert_select "td", "member@markstarkman.com"
    assert_select "tr[data-user-id='#{users(:admin).id}'] td", "Admin"
    assert_select "tr[data-user-id='#{users(:member).id}'] td", text: "Admin", count: 0
    assert_select "tr[data-user-id='#{users(:invitee).id}']" do
      assert_select "td", "—"
      assert_select "td", /Invited/
    end
  end

  test "only pending invitations can be resent, and the invite form is on the page" do
    sign_in_as users(:admin)
    get admin_users_path

    assert_select "form[action='#{admin_invitation_resend_path(users(:invitee))}']"
    assert_select "form[action='#{admin_invitation_resend_path(users(:member))}']", 0
    assert_select "form[action='#{admin_invitations_path}'] input[name=email_address]"
  end

  test "users are ordered by last name, then first name" do
    sign_in_as users(:admin)
    get admin_users_path

    names = css_select("tbody tr td:first-child").map { |cell| cell.text.strip }
    assert_equal [ "Morgan Member", "Mark Starkman", "—" ], names
  end

  test "signing in returns to the admin page that asked for it" do
    get admin_users_path
    post session_path, params: { email_address: "me@markstarkman.com", password: "Foobarbaz!12" }
    assert_redirected_to admin_users_url
  end
end
