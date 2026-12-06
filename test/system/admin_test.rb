require "application_system_test_case"

class AdminTest < ApplicationSystemTestCase
  test "an admin syncs users from WorkOS" do
    users(:sam).update!(admin: true)
    visit root_url
    click_on "Sign in"
    click_on "Admin"

    click_on "Sync WorkOS"

    assert_text "Syncing users from WorkOS"
  end
end
