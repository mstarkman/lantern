require "application_system_test_case"

class SettingsTest < ApplicationSystemTestCase
  test "changing your name and email" do
    visit root_url
    click_on "Sign in"
    click_on "Settings"

    assert_field "First name", with: "Sam"
    fill_in "First name", with: "Samantha"
    fill_in "Email", with: "samantha@example.com"
    click_on "Save"

    assert_text "Your settings are saved."
    assert_field "First name", with: "Samantha"
    assert_text "samantha@example.com" # the header

    fill_in "Last name", with: ""
    click_on "Save"

    # The browser's own required-field check catches it before it is sent.
    assert_field "Last name", with: ""
    assert_equal "Rivera", users(:sam).reload.last_name
  end
end
