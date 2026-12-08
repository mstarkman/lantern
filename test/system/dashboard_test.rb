require "application_system_test_case"

class DashboardTest < ApplicationSystemTestCase
  test "clicking a budget tile opens the budget" do
    sign_in_through_form "me@markstarkman.com"
    assert_no_current_path new_session_path
    visit dashboard_path

    click_on "Vacation fund"

    assert_current_path budget_path(budgets(:vacation_fund))
    assert_selector "main h1", text: "Vacation fund"
  end
end
