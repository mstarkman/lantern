require "application_system_test_case"

class SignInTest < ApplicationSystemTestCase
  test "sign in, land on the dashboard, sign out" do
    sign_in_through_form "member@markstarkman.com"
    assert_current_path dashboard_path
    assert_text "Dashboard"
    within("[data-sidebar=sidebar]:not([data-mobile])") { click_on "Morgan Member" }
    click_on "Sign out"
    assert_current_path new_session_path
  end
end
