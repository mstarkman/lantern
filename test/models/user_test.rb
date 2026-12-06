require "test_helper"

class UserTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  VALID = "Foobarbaz!12"

  def user_with(password)
    User.new(email_address: "new@example.com", password: password, password_confirmation: password)
  end

  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "a password meeting every rule is valid" do
    assert user_with(VALID).valid?
  end

  test "password rules each report their own error" do
    {
      "Fb!12abc"      => "Password must be at least 12 characters",
      "foobarbaz!123" => "Password must include an uppercase letter",
      "FOOBARBAZ!123" => "Password must include a lowercase letter",
      "Foobarbaz1234" => "Password must include a special character",
      "Foobarbaz!!1x" => "Password must include at least 2 digits"
    }.each do |password, message|
      user = user_with(password)
      assert_not user.valid?, password
      assert_includes user.errors.full_messages, message, password
    end
  end

  test "rules are skipped when no new password is given" do
    user = users(:member)
    assert user.update(email_address: "renamed@markstarkman.com")
  end

  test "a whitespace-only password is checked against the rules" do
    user = user_with(" " * 12)
    assert_not user.valid?
    assert_includes user.errors.full_messages, "Password must include an uppercase letter"
  end

  test "email address must look like an email" do
    user = user_with(VALID)
    user.email_address = "not-an-email"
    assert_not user.valid?
  end

  test "change_password rejects a blank password and changes nothing" do
    user = users(:member)
    assert_no_changes -> { user.reload.password_digest } do
      assert_not user.change_password(password: "", password_confirmation: "")
    end
    assert_includes user.errors.full_messages, "Password can't be blank"
  end

  test "change_password rejects a mismatch" do
    assert_not users(:member).change_password(password: VALID, password_confirmation: "Other!pass12")
  end

  test "change_password sets a valid password" do
    user = users(:member)
    assert user.change_password(password: "Newpassword!34", password_confirmation: "Newpassword!34")
    assert user.reload.authenticate("Newpassword!34")
  end

  test "admin defaults to false" do
    assert_not User.new.admin?
  end

  test "invitation token expires after 7 days" do
    token = users(:invitee).generate_token_for(:invitation)
    travel 7.days + 1.minute
    assert_nil User.find_by_token_for(:invitation, token)
  end

  test "accepting sets the password and is single-use" do
    invitee = users(:invitee)
    token = invitee.generate_token_for(:invitation)
    assert invitee.accept_invitation(password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12")
    assert_not invitee.reload.invited?
    assert_nil User.find_by_token_for(:invitation, token)
  end

  test "accepting with a blank password fails and stays invited" do
    invitee = users(:invitee)
    assert_not invitee.accept_invitation(password: "", password_confirmation: "")
    assert invitee.reload.invited?
  end

  test "active and invited scopes" do
    assert_includes User.invited, users(:invitee)
    assert_includes User.active, users(:member)
    assert_not_includes User.active, users(:invitee)
  end
end
