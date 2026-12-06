require "application_system_test_case"

class SignInTest < ApplicationSystemTestCase
  test "signing in and out" do
    visit root_url
    click_on "Sign in"

    assert_text "Welcome, Sam"
    assert_text "sam@example.com"

    click_on "Sign out"

    assert_text "See where your money goes."
    assert_link "Sign in"
    assert_no_link "Open Lantern"
  end
end
