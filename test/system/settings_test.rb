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
  # without w-full shrinks to its content and squeezes the card. Settings uses
  # a max-w-2xl column (672px less 48px of padding), centered in <main>.
  test "the settings card is full width and centered" do
    sign_in_through_form "member@markstarkman.com"
    assert_no_current_path new_session_path
    visit edit_settings_path
    assert_text "Your profile"
    card = evaluate_script("arguments[0].getBoundingClientRect().toJSON()", find("main .rounded-xl", text: "Your profile"))
    main = evaluate_script("document.querySelector('main').getBoundingClientRect().toJSON()")
    assert_equal 624, card["width"].round
    assert_in_delta main["left"] + main["width"] / 2, card["left"] + card["width"] / 2, 1
  end
end
