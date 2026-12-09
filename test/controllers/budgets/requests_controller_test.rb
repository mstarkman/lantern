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
    # Outlined like the requester filter: a calendar icon, the month, a chevron.
    assert_select "button[aria-label='Choose a month'] svg", 2
    assert_select "li[data-request-id]", 3
    assert_select "li", text: /Groceries/
    assert_select "li", text: /Holiday gifts/
    assert_select "li", text: /Car registration renewal/
    assert_select "li", text: /Gifts for the family/
    assert_select "[data-month-total]", "$1,139.50"
    assert_select "span", "Total for December 2026"
    assert_select "[aria-current=page]", "Requests"
  end

  test "each row has a toggle to mark it complete or not complete" do
    get budget_requests_url(@budget)

    open_form = "form[action=?][method=post]"
    assert_select open_form, budget_request_completion_path(@budget, budget_requests(:holiday_gifts), month: "2026-12") do
      assert_select "input[name=_method]", 0
      assert_select "button[aria-label=?]:not([aria-pressed])", "Mark Holiday gifts complete"
    end
    assert_select open_form, budget_request_completion_path(@budget, budget_requests(:car_registration), month: "2026-12") do
      assert_select "input[name=_method][value=delete]"
      assert_select "button[aria-label=?]:not([aria-pressed])", "Mark Car registration renewal not complete"
    end
  end

  test "the completion toggle keeps the requester filter" do
    get budget_requests_url(@budget, requested_by: users(:member).id)

    assert_select "form[action=?]", budget_request_completion_path(@budget, budget_requests(:holiday_gifts), month: "2026-12", requested_by: users(:member).id)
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

  test "new preselects the month and has the editor" do
    get new_budget_request_url(@budget, month: "2027-01")

    assert_response :success
    assert_select "head title", "Add a request · Household · Lantern"
    assert_select "select[name=?] option", "budget_request[month]", 8
    assert_select "select[name=?] option[selected][value=?]", "budget_request[month]", "2027-01"
    assert_select "lexxy-editor.lexxy-content[name=?]", "budget_request[description]"
  end

  test "create ignores completed" do
    post budget_requests_url(@budget), params: { budget_request: { title: "Snow tires", amount: "640", month: "2026-12", completed: "1" } }

    assert_not @budget.requests.find_by!(title: "Snow tires").completed?
  end

  test "a malformed month falls back to this month in the form" do
    post budget_requests_url(@budget), params: { budget_request: { title: "Old", amount: "5", month: "garbage" } }

    assert_select "select[name=?] option[selected][value=?]", "budget_request[month]", "2026-12"
  end

  test "a description with markup is shown only as plain text" do
    budget_requests(:groceries).update!(description: '<p>Milk</p><script>alert(1)</script><img src="x" onerror="alert(2)">')
    get budget_requests_url(@budget)

    assert_select "script", text: /alert\(/, count: 0
    assert_no_match(/alert\(/, response.body)
    assert_select "img[onerror]", count: 0
    assert_select "li", text: /Milk/
  end

  test "create adds a request for the signed-in user" do
    assert_difference -> { @budget.requests.count }, 1 do
      post budget_requests_url(@budget), params: { budget_request: {
        title: "Snow tires", amount: "640.50", month: "2026-12", description: "<p>Four tires</p>"
      } }
    end

    request = @budget.requests.find_by!(title: "Snow tires")
    assert_equal 64050, request.amount_cents
    assert_equal users(:member), request.requested_by
    assert_equal "Four tires", request.description.to_plain_text
    assert_redirected_to budget_requests_path(@budget, month: "2026-12")
    assert_equal "Added Snow tires", flash[:success]
  end

  test "create ignores a posted requester" do
    post budget_requests_url(@budget), params: { budget_request: {
      title: "Snow tires", amount: "640.50", month: "2026-12", requested_by_id: users(:admin).id
    } }

    assert_equal users(:member), @budget.requests.find_by!(title: "Snow tires").requested_by
  end

  test "create with bad values shows the errors and keeps the amount" do
    assert_no_difference -> { BudgetRequest.count } do
      post budget_requests_url(@budget), params: { budget_request: { title: "", amount: "12.345", month: "2026-12" } }
    end

    assert_response :unprocessable_content
    assert_select "*", text: "Title can't be blank"
    assert_select "*", text: "Amount can't have fractions of a cent"
    assert_select "input[name=?][value=?]", "budget_request[amount]", "12.345"
  end

  test "create with a month outside the window is rejected" do
    post budget_requests_url(@budget), params: { budget_request: { title: "Old", amount: "5", month: "2026-05" } }

    assert_response :unprocessable_content
    assert_select "*", text: "Month must be between June 2026 and January 2027"
  end

  test "create with a malformed month is rejected" do
    post budget_requests_url(@budget), params: { budget_request: { title: "Old", amount: "5", month: "garbage" } }

    assert_response :unprocessable_content
    assert_select "*", text: "Month can't be blank"
  end

  test "update can't move a request outside the window" do
    patch budget_request_url(@budget, budget_requests(:holiday_gifts)), params: { budget_request: { month: "2027-03" } }

    assert_response :unprocessable_content
    assert_select "*", text: "Month must be between June 2026 and January 2027"
    assert_equal Date.new(2026, 12, 1), budget_requests(:holiday_gifts).reload.month
  end

  test "edit shows the request with a completed box and a delete dialog" do
    get edit_budget_request_url(@budget, budget_requests(:holiday_gifts))

    assert_response :success
    assert_select "head title", "Holiday gifts · Household · Lantern"
    assert_select "input[name=?][value=?]", "budget_request[amount]", "600.00"
    assert_select "input[type=checkbox][name=?]", "budget_request[completed]"
    assert_select "*", text: "Delete request"
    assert_select "a[href=?]", budget_requests_path(@budget, month: "2026-12"), text: "Requests"
  end

  test "update saves the changes" do
    request = budget_requests(:holiday_gifts)
    patch budget_request_url(@budget, request), params: { budget_request: { completed: "1", amount: "650" } }

    assert request.reload.completed?
    assert_equal 65000, request.amount_cents
    assert_redirected_to budget_requests_path(@budget, month: "2026-12")
    assert_equal "Saved Holiday gifts", flash[:success]
  end

  test "update ignores a posted requester and budget" do
    request = budget_requests(:holiday_gifts)
    patch budget_request_url(@budget, request), params: { budget_request: {
      title: "Gifts", requested_by_id: users(:admin).id, requested_by: users(:admin).id, budget_id: budgets(:vacation_fund).id
    } }

    assert_equal users(:member), request.reload.requested_by
    assert_equal @budget, request.budget
  end

  test "update with bad values re-renders" do
    patch budget_request_url(@budget, budget_requests(:holiday_gifts)), params: { budget_request: { amount: "abc" } }

    assert_response :unprocessable_content
    assert_select "*", text: "Amount is not a number"
  end

  test "destroy removes the request" do
    assert_difference -> { BudgetRequest.count }, -1 do
      delete budget_request_url(@budget, budget_requests(:holiday_gifts))
    end

    assert_redirected_to budget_requests_path(@budget, month: "2026-12")
    assert_equal "Deleted Holiday gifts", flash[:success]
  end

  test "a request from another budget is not found" do
    sign_in_as users(:admin)
    other = budgets(:vacation_fund)
    request = budget_requests(:groceries)

    get edit_budget_request_url(other, request)
    assert_response :not_found
    patch budget_request_url(other, request), params: { budget_request: { title: "x" } }
    assert_response :not_found
    assert_no_difference -> { BudgetRequest.count } do
      delete budget_request_url(other, request)
    end
    assert_response :not_found
  end

  test "non-members get a 404 on every action" do
    other = budgets(:vacation_fund)
    request = budget_requests(:groceries)

    get new_budget_request_url(other)
    assert_response :not_found
    post budget_requests_url(other), params: { budget_request: { title: "x", amount: "1", month: "2026-12" } }
    assert_response :not_found
    get edit_budget_request_url(other, request)
    assert_response :not_found
    patch budget_request_url(other, request), params: { budget_request: { title: "x" } }
    assert_response :not_found
    delete budget_request_url(other, request)
    assert_response :not_found
  end
end
