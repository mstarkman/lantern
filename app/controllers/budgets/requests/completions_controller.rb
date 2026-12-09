# Marks a budget request complete (create) or not complete (destroy) from the
# requests list. As in Budgets::RequestsController, the budget is found through
# the signed-in user's budgets, so a budget they aren't a member of is a 404,
# and any member can mark any request in it.
class Budgets::Requests::CompletionsController < SignedInController
  before_action :set_budget_request

  def create
    mark(completed: true)
  end

  def destroy
    mark(completed: false)
  end

  private

  def set_budget_request
    @budget = Current.user.budgets.find(params[:budget_id])
    @budget_request = @budget.requests.find(params[:request_id])
  end

  # Saves through validations. The month doesn't change, so a request whose
  # month has left the window still saves. Back to the request's month,
  # keeping the requester filter; the row itself shows the change, so no flash.
  def mark(completed:)
    @budget_request.update!(completed:)
    redirect_to budget_requests_path(@budget, month: @budget_request.month.strftime("%Y-%m"),
                                              requested_by: params[:requested_by].presence)
  end
end
