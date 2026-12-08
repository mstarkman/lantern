require "application_system_test_case"

class ManageUsersTest < ApplicationSystemTestCase
  test "remove a user after confirming" do
    sign_in_through_form "me@markstarkman.com"
    assert_current_path dashboard_path
    visit admin_users_path
    row = "tr[data-user-id='#{users(:member).id}']"

    within(row) { click_on "Remove" }
    assert_text "Remove Morgan Member?"
    click_on "Cancel"
    assert_no_text "Remove Morgan Member?"
    assert_selector row

    within(row) { click_on "Remove" }
    within("[role=alertdialog]") { click_on "Remove" }

    assert_text "Removed Morgan Member"
    assert_no_selector row
  end
end
