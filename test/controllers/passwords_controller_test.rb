require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:member) }

  test "new" do
    get new_password_path
    assert_response :success
    assert_select "head title", "Reset your password · Lantern"
    assert_select "form[action='#{passwords_path}'] input[type=email][name=email_address]"
    assert_select "form button[type=submit]", "Send reset link"
  end

  test "create" do
    post passwords_path, params: { email_address: @user.email_address }
    assert_enqueued_email_with PasswordsMailer, :reset, args: [ @user ]
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "reset instructions sent"
  end

  test "create for an unknown user redirects but sends no mail" do
    post passwords_path, params: { email_address: "missing-user@example.com" }
    assert_enqueued_emails 0
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "reset instructions sent"
  end

  test "invited users get no reset email" do
    post passwords_path, params: { email_address: "invitee@example.com" }
    assert_enqueued_emails 0
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "reset instructions sent"
  end

  test "edit" do
    get edit_password_path(@user.password_reset_token)
    assert_response :success
  end

  test "edit with invalid password reset token" do
    get edit_password_path("invalid token")
    assert_redirected_to new_password_path

    follow_redirect!
    assert_notice "reset link is invalid"
  end

  test "update with a valid password resets it and signs out everywhere" do
    sign_in_as @user
    assert_changes -> { @user.reload.password_digest } do
      put password_path(@user.password_reset_token), params: { password: "Newpassword!34", password_confirmation: "Newpassword!34" }
    end
    assert_redirected_to new_session_path
    assert_empty @user.sessions.reload
  end

  test "update that breaks a rule re-renders with the rule's message" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "short", password_confirmation: "short" }
    end
    assert_response :unprocessable_content
    assert_select "[data-ruby-ui--form-field-target=error]", /must be at least 12 characters/
  end

  test "update with a blank password changes nothing" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "", password_confirmation: "" }
    end
    assert_response :unprocessable_content
    assert_select "[data-ruby-ui--form-field-target=error]", /can't be blank/
  end

  test "update with non-matching passwords re-renders" do
    put password_path(@user.password_reset_token), params: { password: "Foobarbaz!12", password_confirmation: "Foobarbaz!13" }
    assert_response :unprocessable_content
    assert_select "[data-ruby-ui--form-field-target=error]", /doesn't match/
  end

  private
    def assert_notice(text)
      assert_select "div", /#{text}/
    end
end
