# A budget's own page. It looks the budget up through the signed-in user's
# budgets, so a budget you aren't a member of is a 404, the same as one that
# doesn't exist.
class BudgetsController < SignedInController
  def show
    budget = Current.user.budgets.find(params[:id])
    month = Date.current.beginning_of_month
    requests = budget.requests.where(month:)
    render Views::Budgets::Show.new(budget:, month:, count: requests.count, total_cents: requests.sum(:amount_cents))
  end
end
