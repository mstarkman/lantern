require "application_system_test_case"

class BrowserResetTest < ApplicationSystemTestCase
  test "resetting the browser clears cookies and local storage for the app" do
    visit "/up"
    execute_script("localStorage.setItem('probe', '1'); document.cookie = 'probe=1; path=/'")

    Capybara.reset_sessions!

    visit "/up"
    assert_nil evaluate_script("localStorage.getItem('probe')")
    assert_no_match(/probe=1/, evaluate_script("document.cookie"))
  end
end
