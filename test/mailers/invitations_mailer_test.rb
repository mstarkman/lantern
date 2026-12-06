require "test_helper"

class InvitationsMailerTest < ActionMailer::TestCase
  test "invite links to the set-password page" do
    user = users(:invitee)
    mail = InvitationsMailer.invite(user)
    assert_equal "You're invited to Lantern", mail.subject
    assert_equal [ "invitee@example.com" ], mail.to
    assert_equal [ "no-reply@markstarkman.com" ], mail.from
    token = mail.text_part.body.to_s[%r{/invitations/([^/\s]+)/edit}, 1]
    assert_equal user, User.find_by_token_for(:invitation, token)
    assert_match "expires in 7 days", mail.html_part.body.to_s
  end
end
