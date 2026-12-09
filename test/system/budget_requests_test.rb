require "application_system_test_case"

class BudgetRequestsSystemTest < ApplicationSystemTestCase
  setup { travel_to Time.zone.local(2026, 12, 8, 12) }
  teardown { travel_back }

  test "browse months, filter, then add, edit and delete a request" do
    sign_in_through_form "me@markstarkman.com"
    assert_no_current_path new_session_path

    visit dashboard_path
    click_on "Household"
    click_on "Requests"
    assert_selector "h1", text: "Requests"
    assert_text "December 2026"

    find("[aria-label='Choose a month']").click
    click_on "November 2026"
    assert_text "No requests for November 2026"

    find("[aria-label='Choose a month']").click
    click_on "December 2026"
    assert_text "Groceries"

    find("[aria-label='Filter by who requested']").click
    click_on "Morgan Member"
    assert_text "Morgan's total for December 2026"

    click_on "Add request", match: :first
    fill_in "Title", with: "Snow tires"
    fill_in "Amount", with: "640"
    find("lexxy-editor [contenteditable]").click
    find("lexxy-editor [contenteditable]").send_keys("Winter set for the car")
    click_on "Add request"
    assert_text "Added Snow tires"
    assert_text "Winter set for the car"

    find("[aria-label='Mark Snow tires complete']").click
    assert_selector "[aria-label='Mark Snow tires not complete']"
    within("li", text: "Snow tires") { assert_text "Completed" }
    find("[aria-label='Mark Snow tires not complete']").click
    assert_selector "[aria-label='Mark Snow tires complete']"
    within("li", text: "Snow tires") { assert_no_text "Completed" }

    find("[aria-label='Edit Snow tires']").click
    check "Completed"
    click_on "Save request"
    assert_text "Saved Snow tires"
    assert_text "Completed"

    find("[aria-label='Edit Snow tires']").click
    click_on "Delete request"
    within("[role=alertdialog]") { click_on "Delete" }
    assert_text "Deleted Snow tires"
    assert_no_text "Winter set for the car"
  end
end
