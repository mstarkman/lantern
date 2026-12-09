# A budget's requests, one month at a time. Every action finds the budget
# through the signed-in user's budgets, so a budget they aren't a member of is
# a 404. Any member can see, add, edit and delete any request in it; the
# requester is always the signed-in user on create and never comes from params.
class Budgets::RequestsController < SignedInController
  before_action :set_budget
  before_action :set_budget_request, only: %i[edit update destroy]

  def index
    month = selected_month
    members = @budget.users.order(:first_name, :last_name).to_a
    requester = members.find { |user| user.id.to_s == params[:requested_by].to_s }
    requests = @budget.requests.where(month:).includes(:requested_by).with_rich_text_description.order(:created_at, :id)
    requests = requests.where(requested_by: requester) if requester
    render Views::Budgets::Requests::Index.new(budget: @budget, month:, requests:, months: BudgetRequest.visible_months, members:, requester:)
  end

  def new
    budget_request = @budget.requests.new(month: selected_month)
    render Views::Budgets::Requests::New.new(budget: @budget, request: budget_request, months: BudgetRequest.visible_months)
  end

  def create
    budget_request = @budget.requests.new(request_params)
    budget_request.requested_by = Current.user
    if budget_request.save
      redirect_to budget_requests_path(@budget, month: month_param(budget_request.month)), success: "Added #{budget_request.title}"
    else
      render Views::Budgets::Requests::New.new(budget: @budget, request: budget_request, months: BudgetRequest.visible_months, amount_input: params.dig(:budget_request, :amount)),
             status: :unprocessable_content
    end
  end

  def edit
    render Views::Budgets::Requests::Edit.new(budget: @budget, request: @budget_request, months: BudgetRequest.visible_months)
  end

  def update
    if @budget_request.update(request_params(completed: true))
      redirect_to budget_requests_path(@budget, month: month_param(@budget_request.month)), success: "Saved #{@budget_request.title}"
    else
      render Views::Budgets::Requests::Edit.new(budget: @budget, request: @budget_request, months: BudgetRequest.visible_months, amount_input: params.dig(:budget_request, :amount)),
             status: :unprocessable_content
    end
  end

  def destroy
    @budget_request.destroy
    redirect_to budget_requests_path(@budget, month: month_param(@budget_request.month)), success: "Deleted #{@budget_request.title}"
  end

  private

  def set_budget
    @budget = Current.user.budgets.find(params[:budget_id])
  end

  def set_budget_request
    @budget_request = @budget.requests.find(params[:id])
  end

  # Never requested_by or budget_id. completed is accepted on update only. A
  # malformed month becomes nil, so the model reports it.
  def request_params(completed: false)
    permitted = %i[title amount month description]
    permitted << :completed if completed
    attrs = params.expect(budget_request: [ *permitted ])
    attrs[:month] = (Date.strptime(attrs[:month].to_s, "%Y-%m") rescue nil) if attrs.key?(:month)
    attrs
  end

  # The month to show: the "YYYY-MM" param if it's in the window, else this month.
  def selected_month
    month = Date.strptime(params[:month].to_s, "%Y-%m") rescue nil
    BudgetRequest.visible_months.include?(month) ? month : Date.current.beginning_of_month
  end

  def month_param(date) = date.strftime("%Y-%m")
end
