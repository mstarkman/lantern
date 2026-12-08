require "test_helper"

class DashboardsControllerTest < ActionDispatch::IntegrationTest
  test "dashboard is a singular resource served by DashboardsController" do
    assert_routing({ method: "get", path: "/dashboard" }, { controller: "dashboards", action: "show" })
  end

  test "/home no longer routes" do
    sign_in_as users(:member)
    get "/home"
    assert_response :not_found
  end

  test "signed-out visitors are sent to sign in" do
    get dashboard_url
    assert_redirected_to new_session_path
  end

  test "dashboard renders inside the app layout" do
    sign_in_as users(:member)
    get dashboard_url

    assert_response :success
    assert_select "head title", "Dashboard · Lantern"
    assert_select "[data-sidebar=sidebar]"
    assert_select "main h1", "Dashboard"
  end

  test "shows a tile linking to each of the user's budgets, sorted by name" do
    sign_in_as users(:admin)
    get dashboard_url

    assert_select "main a[data-budget-tile]", 2
    assert_select "main a[data-budget-tile]" do |tiles|
      assert_equal [ budget_path(budgets(:household)), budget_path(budgets(:vacation_fund)) ], tiles.map { it["href"] }
      assert_equal [ "Household", "Vacation fund" ], tiles.map { it.at("h2").text }
    end
    assert_select "main [data-empty-state]", 0
  end

  test "sorts budgets by name ignoring case" do
    budgets(:vacation_fund).update!(name: "allowance")
    sign_in_as users(:admin)
    get dashboard_url

    assert_select "main a[data-budget-tile] h2" do |names|
      assert_equal [ "allowance", "Household" ], names.map(&:text)
    end
  end

  test "shows only the budgets the user belongs to" do
    sign_in_as users(:member)
    get dashboard_url

    assert_select "main a[data-budget-tile]", 1
    assert_select "main a[href=?]", budget_path(budgets(:household))
    assert_select "main a[href=?]", budget_path(budgets(:vacation_fund)), count: 0
  end

  test "marks the budgets the user is an admin of" do
    sign_in_as users(:admin)
    get dashboard_url
    assert_select "main a[data-budget-tile=?]", budgets(:household).id.to_s, text: /Admin/

    sign_in_as users(:member)
    get dashboard_url
    assert_select "main a[data-budget-tile=?]", budgets(:household).id.to_s do
      assert_select "span", text: "Admin", count: 0
    end
  end

  test "badges only the budgets the user is an admin of" do
    budgets(:vacation_fund).memberships.create!(user: users(:member), access_level: :admin)
    sign_in_as users(:member)
    get dashboard_url

    assert_select "main a[data-budget-tile=?]", budgets(:vacation_fund).id.to_s, text: /Admin/
    assert_select "main a[data-budget-tile=?]", budgets(:household).id.to_s do
      assert_select "span", text: "Admin", count: 0
    end
  end

  test "a user with no budgets sees an empty state" do
    budget_memberships(:household_member).destroy!
    sign_in_as users(:member)
    get dashboard_url

    assert_select "main a[data-budget-tile]", 0
    assert_select "main [data-empty-state] [role=heading]", "No budgets yet"
    assert_select "main [data-empty-state] a", 0
  end

  test "an app admin with no budgets gets a link to create one" do
    BudgetMembership.where(user: users(:admin)).delete_all
    sign_in_as users(:admin)
    get dashboard_url

    assert_select "main [data-empty-state] a[href=?]", admin_budgets_path, text: "Create a budget"
  end
end
