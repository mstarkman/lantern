# A budget's requests, one month at a time. Every action finds the budget
# through the signed-in user's budgets, so a budget they aren't a member of is
# a 404. Any member can see any request in it.
class Budgets::RequestsController < SignedInController
  before_action :set_budget

  def index
    month = selected_month
    members = @budget.users.order(:first_name, :last_name).to_a
    requester = members.find { |user| user.id.to_s == params[:requested_by].to_s }
    requests = @budget.requests.where(month:).includes(:requested_by).with_rich_text_description.order(:created_at, :id)
    requests = requests.where(requested_by: requester) if requester
    render Views::Budgets::Requests::Index.new(budget: @budget, month:, requests:, months: BudgetRequest.visible_months, members:, requester:)
  end

  private

  def set_budget
    @budget = Current.user.budgets.find(params[:budget_id])
  end

  # The month to show: the "YYYY-MM" param if it's in the window, else this month.
  def selected_month
    month = Date.strptime(params[:month].to_s, "%Y-%m") rescue nil
    BudgetRequest.visible_months.include?(month) ? month : Date.current.beginning_of_month
  end

  def month_param(date) = date.strftime("%Y-%m")
end
