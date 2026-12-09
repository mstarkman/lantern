require "test_helper"

class Budgets::Requests::CompletionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2026, 12, 8, 12)
    sign_in_as users(:member)
    @budget = budgets(:household)
  end

  test "signed-out visitors are sent to sign in" do
    delete session_url
    post budget_request_completion_url(@budget, budget_requests(:holiday_gifts))
    assert_redirected_to new_session_path
    assert_not budget_requests(:holiday_gifts).reload.completed?
  end

  test "create marks a request complete and returns to its month" do
    post budget_request_completion_url(@budget, budget_requests(:holiday_gifts))

    assert_redirected_to budget_requests_path(@budget, month: "2026-12")
    assert budget_requests(:holiday_gifts).reload.completed?
  end

  test "destroy marks a request not complete" do
    delete budget_request_completion_url(@budget, budget_requests(:car_registration))

    assert_redirected_to budget_requests_path(@budget, month: "2026-12")
    assert_not budget_requests(:car_registration).reload.completed?
  end

  test "any member can mark someone else's request" do
    post budget_request_completion_url(@budget, budget_requests(:car_registration))
    assert budget_requests(:car_registration).reload.completed?
  end

  test "the requester filter is kept" do
    post budget_request_completion_url(@budget, budget_requests(:holiday_gifts), requested_by: users(:member).id)

    assert_redirected_to budget_requests_path(@budget, month: "2026-12", requested_by: users(:member).id)
  end

  test "a request whose month has left the window can still be marked" do
    budget_requests(:holiday_gifts).update_column(:month, Date.new(2026, 3, 1))

    post budget_request_completion_url(@budget, budget_requests(:holiday_gifts))

    assert budget_requests(:holiday_gifts).reload.completed?
  end

  test "a budget the user isn't a member of is not found" do
    post budget_request_completion_url(budgets(:vacation_fund), budget_requests(:holiday_gifts))
    assert_response :not_found
    delete budget_request_completion_url(budgets(:vacation_fund), budget_requests(:car_registration))
    assert_response :not_found
    assert_not budget_requests(:holiday_gifts).reload.completed?
    assert budget_requests(:car_registration).reload.completed?
  end

  test "a request from another budget is not found" do
    sign_in_as users(:admin) # a member of both household and vacation_fund

    post budget_request_completion_url(budgets(:vacation_fund), budget_requests(:holiday_gifts))
    assert_response :not_found
    delete budget_request_completion_url(budgets(:vacation_fund), budget_requests(:car_registration))
    assert_response :not_found

    assert_not budget_requests(:holiday_gifts).reload.completed?
    assert budget_requests(:car_registration).reload.completed?
  end

  test "an unknown request is not found" do
    post budget_request_completion_url(@budget, request_id: 0)
    assert_response :not_found
  end
end
