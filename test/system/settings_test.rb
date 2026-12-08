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

  # On wide screens the toast is centered over the Settings card, not the
  # window (the sidebar takes the left of the window).
  test "the flash toast is centered over the settings card" do
    sign_in_through_form "member@markstarkman.com"
    assert_no_current_path new_session_path
    visit edit_settings_path
    click_on "Save"
    assert_selector "#flash-success", text: "Settings saved"
    # The toast list, not the toast: the toast slides in, the list doesn't move.
    list = evaluate_script("document.getElementById('ruby-ui-toaster').getBoundingClientRect().toJSON()")
    card = evaluate_script("arguments[0].getBoundingClientRect().toJSON()", find("main .rounded-xl", text: "Your profile"))
    assert_in_delta card["left"] + card["width"] / 2, list["left"] + list["width"] / 2, 1
  end

  # On narrow screens the toast must start below the top bar, or it covers
  # the sidebar trigger until it closes.
  test "on a narrow screen the flash toast sits below the menu button" do
    page.current_window.resize_to(390, 844)
    sign_in_through_form "member@markstarkman.com"
    assert_no_current_path new_session_path
    visit edit_settings_path
    click_on "Save"
    assert_selector "#flash-success", text: "Settings saved"
    trigger = find("[data-sidebar=trigger]", visible: true)
    # The toast list, not the toast: the toast slides in, the list doesn't move.
    toast_top = evaluate_script("document.getElementById('ruby-ui-toaster').getBoundingClientRect().top")
    trigger_bottom = evaluate_script("arguments[0].getBoundingClientRect().bottom", trigger)
    assert_operator toast_top, :>=, trigger_bottom
  ensure
    page.current_window.resize_to(1400, 1400)
  end
end
