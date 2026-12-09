require "test_helper"

class UserTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper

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
    assert invitee.accept_invitation(first_name: "Ivy", last_name: "Invitee",
                                     password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12")
    assert_not invitee.reload.invited?
    assert_nil User.find_by_token_for(:invitation, token)
  end

  test "accepting with a blank password fails and stays invited" do
    invitee = users(:invitee)
    assert_not invitee.accept_invitation(first_name: "Ivy", last_name: "Invitee", password: "", password_confirmation: "")
    assert invitee.reload.invited?
  end

  test "accept_invitation needs names" do
    invitee = users(:invitee)
    assert_not invitee.accept_invitation(first_name: "", last_name: "X",
                                         password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12")
    assert invitee.reload.invited?

    assert invitee.accept_invitation(first_name: "Ivy", last_name: "X",
                                     password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12")
    assert_equal "Ivy X", invitee.reload.full_name
  end

  test "names are squished" do
    user = User.new(first_name: "  Ada  ", last_name: " Love  lace ")
    assert_equal "Ada", user.first_name
    assert_equal "Love lace", user.last_name
  end

  test "profile context requires both names" do
    user = users(:member)
    user.first_name = "   "
    assert_not user.valid?(:profile)
    assert_includes user.errors[:first_name], "can't be blank"
    assert user.valid?
  end

  test "full_name and initials" do
    assert_equal "Mark Starkman", users(:admin).full_name
    assert_equal "MS", users(:admin).initials
  end

  test "full_name and initials fall back to the email" do
    assert_equal "invitee@example.com", users(:invitee).full_name
    assert_equal "I", users(:invitee).initials
  end

  test "a user without a name can still change their password" do
    user = users(:member)
    user.update_columns(first_name: nil, last_name: nil)
    assert user.change_password(password: "Newpassword!34", password_confirmation: "Newpassword!34")
    assert user.reload.authenticate("Newpassword!34")
  end

  test "name_missing? when either name is blank" do
    assert users(:invitee).name_missing?
    assert_not users(:member).name_missing?
  end

  test "active and invited scopes" do
    assert_includes User.invited, users(:invitee)
    assert_includes User.active, users(:member)
    assert_not_includes User.active, users(:invitee)
  end

  test "invite creates an invited user and sends the email" do
    user = nil
    assert_enqueued_emails(1) { user = User.invite(" New@Example.com ") }
    assert user.persisted?
    assert_equal "new@example.com", user.email_address
    assert user.invited?
    assert_not user.admin?
  end

  test "invite reports a concurrent duplicate instead of raising" do
    original_new = User.method(:new)
    calls = 0
    User.define_singleton_method(:new) do |*args, **kwargs|
      calls += 1
      user = original_new.call(*args, **kwargs)
      if calls == 1
        user.define_singleton_method(:send_invitation!) { raise ActiveRecord::RecordNotUnique, "duplicate key" }
      end
      user
    end

    user = User.invite("racer@example.com")
    assert_includes user.errors[:email_address], "already has an account"
    assert_not user.persisted?
  ensure
    User.singleton_class.send(:remove_method, :new)
  end

  test "inviting an invited address resends instead of duplicating" do
    assert_no_difference("User.count") { User.invite("INVITEE@example.com ") }
    assert_enqueued_emails 1
  end

  test "inviting an active user returns an error and sends nothing" do
    user = User.invite("member@markstarkman.com")
    assert_includes user.errors.full_messages, "Email address already has an account"
    assert_enqueued_emails 0
  end

  test "inviting an invalid address returns validation errors" do
    assert_not_empty User.invite("nope").errors[:email_address]
  end

  test "invitation token stops working after a resend, even in the same second" do
    invitee = users(:invitee)
    start = Time.zone.parse("2026-12-06 12:00:00")
    token = nil
    travel_to(start) do
      invitee.send_invitation!
      token = invitee.generate_token_for(:invitation)
    end
    # Half a second later: same second, so a token built from invitation_sent_at.to_i would still match.
    travel_to(start + 0.5.seconds, with_usec: true) do
      invitee.send_invitation!
      assert_nil User.find_by_token_for(:invitation, token)
    end
  end

  test "theme defaults to system" do
    assert_equal "system", User.new.theme
  end

  test "theme must be light, dark or system" do
    user = users(:admin)
    assert_not user.update(theme: "blue")
    assert user.errors.of_kind?(:theme, :inclusion)
  end

  test "lists the budgets the user can access" do
    assert_equal [ budgets(:household) ], users(:member).budgets
    assert_empty users(:invitee).budgets
  end

  test "destroying a user removes their budget access but keeps the budget" do
    assert_difference "BudgetMembership.count", -1 do
      assert_no_difference "Budget.count" do
        users(:member).destroy!
      end
    end
    assert_equal [ users(:admin) ], budgets(:household).users
  end

  test "lists the budget requests the user made" do
    assert_equal [ budget_requests(:groceries), budget_requests(:holiday_gifts) ].sort_by(&:id), users(:member).budget_requests.sort_by(&:id)
  end

  test "removing a user keeps their budget requests" do
    assert_no_difference "BudgetRequest.count" do
      users(:member).destroy!
    end
    assert_nil budget_requests(:groceries).reload.requested_by
  end
end
