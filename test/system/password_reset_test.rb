require "application_system_test_case"

class PasswordResetTest < ApplicationSystemTestCase
  test "submitting the forgot-password form without an email shows an inline error" do
    visit new_password_path
    click_button "Send reset link"
    assert_selector "[data-ruby-ui--form-field-target=error]", visible: true, text: /\S/
  end
end
