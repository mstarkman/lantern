require "test_helper"

class Budgets::RequestsControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2026, 12, 8, 12)
    sign_in_as users(:member)
    @budget = budgets(:household)
  end

  test "signed-out visitors are sent to sign in" do
    delete session_url
    get budget_requests_url(@budget)
    assert_redirected_to new_session_path
  end

  test "index shows the current month's requests and total" do
    get budget_requests_url(@budget)

    assert_response :success
    assert_select "head title", "Requests · Household · Lantern"
    assert_select "button", text: /December 2026/
    assert_select "li[data-request-id]", 3
    assert_select "li", text: /Groceries/
    assert_select "li", text: /Holiday gifts/
    assert_select "li", text: /Car registration renewal/
    assert_select "li", text: /Gifts for the family/
    assert_select "[data-month-total]", "$1,139.50"
    assert_select "span", "Total for December 2026"
    assert_select "[aria-current=page]", "Requests"
  end

  test "month switches to another month" do
    get budget_requests_url(@budget, month: "2027-01")

    assert_select "li", text: /Vacation deposit/
    assert_select "li", text: /Groceries/, count: 0
  end

  test "an empty month shows an empty state" do
    get budget_requests_url(@budget, month: "2026-06")

    assert_response :success
    assert_select "*", text: "No requests for June 2026"
  end

  test "a month outside the window or malformed shows the current month" do
    [ "2026-05", "garbage", "2027-02" ].each do |month|
      get budget_requests_url(@budget, month:)
      assert_select "button", text: /December 2026/
      assert_select "li[data-request-id]", 3
    end
  end

  test "the next arrow is disabled on the last month and the previous on the first" do
    get budget_requests_url(@budget, month: "2027-01")
    assert_select "a[aria-label^='Previous month']"
    assert_select "button[disabled][aria-label='Next month']"
    assert_select "a[aria-label^='Next month']", count: 0

    get budget_requests_url(@budget, month: "2026-06")
    assert_select "button[disabled][aria-label='Previous month']"
    assert_select "a[aria-label^='Previous month']", count: 0
    assert_select "a[aria-label='Next month: July 2026']"
  end

  test "the month menu lists the eight months, newest first, and marks this month" do
    get budget_requests_url(@budget)

    links = css_select("[data-ruby-ui--dropdown-menu-target=content] a").select { |a| a.text =~ /20\d\d/ }
    assert_equal 8, links.size
    assert_match(/January 2027/, links.first.text)
    assert_match(/December 2026.*This month/m, links.second.text)
  end

  test "requested_by filters to one member" do
    get budget_requests_url(@budget, requested_by: users(:member).id)

    assert_select "li", text: /Groceries/
    assert_select "li", text: /Holiday gifts/
    assert_select "li", text: /Car registration/, count: 0
    assert_select "span", "Morgan's total for December 2026"
    assert_select "[data-month-total]", "$1,050.00"
    assert_select "a[href=?]", budget_requests_path(@budget, month: "2027-01", requested_by: users(:member).id)
  end

  test "requested_by that isn't a member or is garbage shows everyone" do
    [ users(:invitee).id, "abc" ].each do |value|
      get budget_requests_url(@budget, requested_by: value)
      assert_response :success
      assert_select "li[data-request-id]", 3
    end
  end

  test "a filtered month with nothing offers to show everyone" do
    get budget_requests_url(@budget, month: "2027-01", requested_by: users(:member).id)

    assert_select "*", text: "No requests from Morgan Member in January 2027"
    assert_select "a[href=?]", budget_requests_path(@budget, month: "2027-01"), text: "Show everyone"
  end

  test "a removed requester shows as a former member" do
    budget_requests(:groceries).update_column(:requested_by_id, nil)
    get budget_requests_url(@budget)

    assert_select "li", text: /Requested by a former member/
  end

  test "a budget the user isn't a member of is not found" do
    get budget_requests_url(budgets(:vacation_fund))
    assert_response :not_found
  end
end
