require "test_helper"

class InvitationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @invitee = users(:invitee)
    @token = @invitee.generate_token_for(:invitation)
  end

  test "the link shows the set-up-your-account page" do
    get edit_invitation_path(@token)
    assert_response :success
    assert_select "head title", "Set up your account · Lantern"
    assert_select "input[name=first_name][required]"
    assert_select "input[name=last_name][required]"
    assert_select "main", /Signing in as invitee@example.com/
  end

  test "setting a valid password signs in and lands on the dashboard" do
    patch invitation_path(@token), params: { first_name: "Ivy", last_name: "Invitee", password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12" }
    assert_redirected_to dashboard_path
    assert_not @invitee.reload.invited?
    follow_redirect!
    assert_response :success
  end

  test "a missing name re-renders and keeps the invite" do
    patch invitation_path(@token), params: { first_name: "", last_name: "Invitee",
                                             password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12" }
    assert_response :unprocessable_content
    assert @invitee.reload.invited?
    assert_select "[data-ruby-ui--form-field-target=error]", /can't be blank/
  end

  test "an invalid password re-renders with errors and keeps the invite" do
    patch invitation_path(@token), params: { first_name: "Ivy", last_name: "Invitee", password: "short", password_confirmation: "short" }
    assert_response :unprocessable_content
    assert @invitee.reload.invited?
  end

  test "a blank password re-renders and keeps the invite" do
    patch invitation_path(@token), params: { first_name: "Ivy", last_name: "Invitee", password: "", password_confirmation: "" }
    assert_response :unprocessable_content
    assert @invitee.reload.invited?
  end

  test "a failed accept leaves the link usable" do
    patch invitation_path(@token), params: { first_name: "Ivy", last_name: "Invitee", password: "abcdefghijkl", password_confirmation: "abcdefghijkl" }
    assert_response :unprocessable_content
    patch invitation_path(@token), params: { first_name: "Ivy", last_name: "Invitee", password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12" }
    assert_redirected_to dashboard_path
    assert_not @invitee.reload.invited?
  end

  test "replaying the accept after success is rejected" do
    patch invitation_path(@token), params: { first_name: "Ivy", last_name: "Invitee", password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12" }
    assert_redirected_to dashboard_path
    sign_out
    patch invitation_path(@token), params: { first_name: "Ivy", last_name: "Invitee", password: "Another!pass34", password_confirmation: "Another!pass34" }
    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "[data-flash=alert]", /expired or was already used/
    assert User.authenticate_by(email_address: "invitee@example.com", password: "Foobarbaz!12")
    assert_nil User.authenticate_by(email_address: "invitee@example.com", password: "Another!pass34")
  end

  test "expired and bogus links redirect to sign in" do
    expired = @token
    travel 8.days
    get edit_invitation_path(expired)
    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "[data-flash=alert]", /expired or was already used/

    get edit_invitation_path("bogus")
    assert_redirected_to new_session_path
  end

  test "a link stops working once it has been used" do
    patch invitation_path(@token), params: { first_name: "Ivy", last_name: "Invitee", password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12" }
    delete session_path
    get edit_invitation_path(@token)
    assert_redirected_to new_session_path
  end

  test "a token for an active user is rejected" do
    token = users(:member).generate_token_for(:invitation)
    get edit_invitation_path(token)
    assert_redirected_to new_session_path
  end
end
