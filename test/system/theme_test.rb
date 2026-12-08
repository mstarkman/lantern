require "application_system_test_case"

class ThemeTest < ApplicationSystemTestCase
  COLOR_SCHEME = "getComputedStyle(document.body).colorScheme".freeze

  # Headless Chrome follows the host OS's dark mode, so each test sets the
  # device preference itself. The override outlives Capybara's reset, so it is
  # cleared in `ensure`, or later tests in this browser would inherit it.
  def emulate_device_scheme(value)
    page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-color-scheme", value: value } ])
  end

  def clear_device_scheme
    page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [])
  end

  test "choosing dark in settings switches the page to dark" do
    emulate_device_scheme "light"
    sign_in_through_form "me@markstarkman.com"
    assert_current_path dashboard_path
    visit edit_settings_path
    assert_selector "h1", text: "Settings"
    assert_selector "body.system"
    assert_equal "normal", evaluate_script(COLOR_SCHEME)

    choose "Dark"
    click_on "Save"

    assert_text "Settings saved"
    assert_selector "body.dark"
    assert_equal "dark", evaluate_script(COLOR_SCHEME)
  ensure
    clear_device_scheme
  end

  test "signed-out pages follow the device's dark setting" do
    emulate_device_scheme "dark"
    visit root_path

    assert_selector "body.system"
    assert_equal "dark", evaluate_script(COLOR_SCHEME)
  ensure
    clear_device_scheme
  end
end
