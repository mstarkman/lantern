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

  test "with other users, there's no empty state" do
    sign_in_as users(:admin)
    get admin_users_path

    assert_select "[data-empty-state]", 0
  end

  test "when the admin is the only user, an empty state invites someone" do
    User.where.not(id: users(:admin).id).destroy_all
    sign_in_as users(:admin)
    get admin_users_path

    assert_select "tr[data-user-id='#{users(:admin).id}']"
    assert_select "[data-empty-state] [role=heading]", "It's just you so far"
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

  test "every row links to its edit page" do
    sign_in_as users(:admin)
    get admin_users_path

    User.find_each { |user| assert_select "a[href='#{edit_admin_user_path(user)}']", "Edit" }
  end

  test "non-admins get 404 on edit and update" do
    sign_in_as users(:member)

    get edit_admin_user_path(users(:admin))
    assert_response :not_found

    patch admin_user_path(users(:admin)), params: { first_name: "X", last_name: "Y", email_address: "x@example.com" }
    assert_response :not_found
    assert_equal "me@markstarkman.com", users(:admin).reload.email_address
  end

  test "edit an active user's name and email" do
    sign_in_as users(:admin)
    get edit_admin_user_path(users(:member))
    assert_response :success
    assert_select "input[name=first_name][value=Morgan]"

    patch admin_user_path(users(:member)), params: { first_name: "Mo", last_name: "M", email_address: "mo@example.com" }

    assert_redirected_to admin_users_path
    assert_equal "Saved Mo M", flash[:success]
    assert_equal [ "Mo", "M", "mo@example.com" ], users(:member).reload.values_at(:first_name, :last_name, :email_address)
    assert_enqueued_emails 0
  end

  test "active users need names" do
    sign_in_as users(:admin)
    patch admin_user_path(users(:member)), params: { first_name: "Morgan", last_name: "", email_address: "member@markstarkman.com" }

    assert_response :unprocessable_content
    assert_equal "Member", users(:member).reload.last_name
  end

  test "invited users' form has email only" do
    sign_in_as users(:admin)
    get edit_admin_user_path(users(:invitee))

    assert_select "input[name=email_address][value='invitee@example.com']"
    assert_select "input[name=first_name]", 0
  end

  test "changing an invited user's email sends a fresh invitation and kills the old link" do
    old = users(:invitee).generate_token_for(:invitation)
    sign_in_as users(:admin)

    assert_enqueued_emails 1 do
      patch admin_user_path(users(:invitee)), params: { email_address: "fixed@example.com" }
    end

    assert_redirected_to admin_users_path
    assert_equal "fixed@example.com", users(:invitee).reload.email_address
    assert_nil User.find_by_token_for(:invitation, old)
  end

  test "an invited user's unchanged email sends nothing" do
    sign_in_as users(:admin)

    assert_enqueued_emails 0 do
      patch admin_user_path(users(:invitee)), params: { email_address: "invitee@example.com" }
    end
    assert_redirected_to admin_users_path
  end

  test "an invited user's name params are ignored" do
    sign_in_as users(:admin)
    patch admin_user_path(users(:invitee)), params: { first_name: "Sneaky", email_address: "invitee@example.com" }

    assert_nil users(:invitee).reload.first_name
  end

  test "a taken email re-renders" do
    sign_in_as users(:admin)

    assert_enqueued_emails 0 do
      patch admin_user_path(users(:member)), params: { first_name: "Morgan", last_name: "Member", email_address: "me@markstarkman.com" }
    end

    assert_response :unprocessable_content
    assert_select "[data-ruby-ui--form-field-target=error]", /has already been taken/
    assert_equal "member@markstarkman.com", users(:member).reload.email_address
  end

  test "a taken email for an invited user re-renders and sends nothing" do
    sign_in_as users(:admin)

    assert_enqueued_emails 0 do
      patch admin_user_path(users(:invitee)), params: { email_address: "member@markstarkman.com" }
    end

    assert_response :unprocessable_content
    assert_equal "invitee@example.com", users(:invitee).reload.email_address
  end

  test "admin is not permitted" do
    sign_in_as users(:admin)
    patch admin_user_path(users(:member)), params: { first_name: "Morgan", last_name: "Member", email_address: "member@markstarkman.com", admin: true }

    assert_not users(:member).reload.admin?
  end

  test "remove a user" do
    member = users(:member)
    member.sessions.create!
    sign_in_as users(:admin)

    assert_difference("User.count", -1) { delete admin_user_path(member) }

    assert_redirected_to admin_users_path
    assert_equal "Removed Morgan Member", flash[:success]
    assert_equal 0, Session.where(user_id: member.id).count
  end

  test "admins can't remove themselves" do
    sign_in_as users(:admin)

    assert_no_difference("User.count") { delete admin_user_path(users(:admin)) }

    assert_redirected_to admin_users_path
    assert_equal "You can't remove yourself", flash[:error]
    follow_redirect!
    assert_select "#flash-error[data-variant=error][role=alert]", "You can't remove yourself"
  end

  test "non-admins get 404 on remove" do
    sign_in_as users(:member)

    assert_no_difference("User.count") { delete admin_user_path(users(:admin)) }
    assert_response :not_found
  end

  test "every row but your own has a remove button" do
    sign_in_as users(:admin)
    get admin_users_path

    assert_select "tr[data-user-id='#{users(:member).id}'] form[action='#{admin_user_path(users(:member))}'] input[name=_method][value=delete]"
    assert_select "tr[data-user-id='#{users(:admin).id}'] [data-controller=ruby-ui--alert-dialog]", 0
    assert_select "tr[data-user-id='#{users(:admin).id}'] form[action='#{admin_user_path(users(:admin))}']", 0
  end
end
