require "application_system_test_case"

class ManageBudgetsTest < ApplicationSystemTestCase
  test "create a budget, add a person, make them admin, then remove them" do
    sign_in_through_form "me@markstarkman.com"
    assert_current_path dashboard_path
    visit admin_budgets_path

    fill_in "Name", with: "Groceries"
    select "Mark Starkman", from: "First member"
    click_on "Create budget"
    assert_text "Created Groceries"
    assert_selector "h1", text: "Groceries"

    select "Morgan Member", from: "Person"
    click_on "Add to budget"
    assert_text "Added Morgan Member as a member"

    membership = Budget.find_by!(name: "Groceries").memberships.find_by!(user: users(:member))
    row = "tr[data-membership-id='#{membership.id}']"
    within(row) { click_on "Make admin" }
    assert_text "Morgan Member is now an admin"
    within(row) { assert_text "Admin" }

    within(row) { click_on "Remove" }
    within("[role=alertdialog]") { click_on "Remove" }
    assert_text "Removed Morgan Member"
    assert_no_selector row
  end

  test "add a person as a budget admin with the checkbox" do
    sign_in_through_form "me@markstarkman.com"
    assert_current_path dashboard_path
    visit edit_admin_budget_path(budgets(:vacation_fund))

    select "Morgan Member", from: "Person"
    check "Budget admin"
    click_on "Add to budget"

    assert_text "Added Morgan Member as an admin"
  end
end
