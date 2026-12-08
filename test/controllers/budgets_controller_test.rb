require "test_helper"

class BudgetsControllerTest < ActionDispatch::IntegrationTest
  test "signed-out visitors are sent to sign in" do
    get budget_url(budgets(:household))
    assert_redirected_to new_session_path
  end

  test "a member sees the budget's name" do
    sign_in_as users(:member)
    get budget_url(budgets(:household))

    assert_response :success
    assert_select "head title", "Household · Lantern"
    assert_select "[data-sidebar=sidebar]"
    assert_select "main h1", "Household"
  end

  test "a budget the user isn't a member of is not found" do
    sign_in_as users(:member)
    get budget_url(budgets(:vacation_fund))
    assert_response :not_found
  end

  test "a budget that doesn't exist is not found" do
    sign_in_as users(:member)
    get budget_url(id: 0)
    assert_response :not_found
  end
end
