require "application_system_test_case"

class SignInTest < ApplicationSystemTestCase
  test "sign in, land on home, sign out" do
    sign_in_through_form "member@markstarkman.com"
    assert_current_path home_path
    assert_text "Welcome to Lantern"
    click_on "Sign out"
    assert_current_path new_session_path
  end
end
