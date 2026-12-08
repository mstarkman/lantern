require "application_system_test_case"

class SidebarTest < ApplicationSystemTestCase
  DESKTOP = "[data-sidebar=sidebar]:not([data-mobile])".freeze

  test "the name menu opens upward with settings and sign out" do
    sign_in_through_form "member@markstarkman.com"
    within(DESKTOP) { click_on "Morgan Member" }
    assert_link "Settings"

    menu_top = evaluate_script("document.querySelector('#{DESKTOP} [data-ruby-ui--dropdown-menu-target=content]').getBoundingClientRect().top")
    trigger_top = evaluate_script("document.querySelector('#{DESKTOP} [data-ruby-ui--dropdown-menu-target=trigger]').getBoundingClientRect().top")
    assert_operator menu_top, :<, trigger_top

    click_on "Sign out"
    assert_current_path new_session_path
  end

  test "admins see manage users" do
    sign_in_through_form "me@markstarkman.com"
    within(DESKTOP) { click_on "Mark Starkman" }
    assert_link "Manage users"
  end

  test "long names truncate inside the sidebar" do
    users(:member).update_columns(first_name: "A" * 60)
    sign_in_through_form "member@markstarkman.com"
    assert_selector "#{DESKTOP} [data-sidebar=footer] span.truncate", text: "A" * 10

    name = "document.querySelector('#{DESKTOP} [data-sidebar=footer] span.truncate')"
    assert evaluate_script("#{name}.scrollWidth > #{name}.clientWidth"), "expected the long name to be cut off"

    button_right = evaluate_script("document.querySelector('#{DESKTOP} [data-sidebar=footer] [data-sidebar=menu-button]').getBoundingClientRect().right")
    sidebar_right = evaluate_script("document.querySelector('#{DESKTOP}').getBoundingClientRect().right")
    assert_operator button_right, :<=, sidebar_right
  end
end
