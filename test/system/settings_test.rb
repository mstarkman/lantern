require "application_system_test_case"

class SettingsTest < ApplicationSystemTestCase
  test "change your name in settings" do
    sign_in_through_form "member@markstarkman.com"
    click_on "Settings"
    fill_in "First name", with: "Mo"
    click_on "Save"
    assert_text "Settings saved"
    assert_field "First name", with: "Mo"
  end
end
