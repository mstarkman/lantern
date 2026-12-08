require "application_system_test_case"

class InvitationsTest < ApplicationSystemTestCase
  DESKTOP = "[data-sidebar=sidebar]:not([data-mobile])".freeze

  # The server runs in another thread, so run jobs inline to deliver the email.
  setup do
    @queue_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :inline
  end

  teardown { ActiveJob::Base.queue_adapter = @queue_adapter }

  test "an admin invites someone who sets a password and lands on the dashboard" do
    sign_in_through_form "me@markstarkman.com"
    within(DESKTOP) { click_on "Mark Starkman" }
    click_on "Manage users"
    fill_in "Email address", with: "friend@example.com"
    click_on "Send invitation"
    assert_text "Invitation sent to friend@example.com"
    within(DESKTOP) { click_on "Mark Starkman" }
    click_on "Sign out"

    link = ActionMailer::Base.deliveries.last.text_part.body.to_s[%r{http\S+/invitations/\S+/edit}]
    visit URI(link).request_uri
    fill_in "First name", with: "Fran"
    fill_in "Last name", with: "Friend"
    fill_in "New password", with: "Friendpass!34"
    fill_in "Confirm password", with: "Friendpass!34"
    click_on "Save and sign in"
    assert_current_path dashboard_path
    assert_text "Fran Friend"
  end
end
