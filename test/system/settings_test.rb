require "application_system_test_case"

class SettingsTest < ApplicationSystemTestCase
  test "change your name in settings" do
    sign_in_through_form "member@markstarkman.com"
    within("[data-sidebar=sidebar]:not([data-mobile])") { click_on "Morgan Member" }
    click_on "Settings"
    fill_in "First name", with: "Mo"
    click_on "Save"
    assert_text "Settings saved"
    assert_field "First name", with: "Mo"
  end

  # The page sits in a flex column (SidebarInset), where an mx-auto wrapper
  # without w-full shrinks to its content and squeezes the card.
  test "the settings card uses its full max width" do
    sign_in_through_form "member@markstarkman.com"
    assert_no_current_path new_session_path
    visit edit_settings_path
    assert_text "Your profile"
    card = find("main .rounded-xl", text: "Your profile")
    width = evaluate_script("arguments[0].getBoundingClientRect().width", card)
    assert_equal 576, width.round
  end
end
