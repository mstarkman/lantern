# The admin's Manage budgets page: every budget, with a form to create one,
# and each budget's edit page to rename it and manage its members
# (Admin::Budgets::MembershipsController).
class Admin::BudgetsController < Admin::BaseController
  before_action :set_budget, only: %i[edit update]

  def index
    render_index(Budget.new, user_id: Current.user.id)
  end

  # The first member becomes the budget's admin. An unknown user builds no
  # membership, so Budget#has_a_member reports "A budget needs at least one
  # member." (building one with a nil user would only say "Memberships is
  # invalid").
  def create
    budget = Budget.new(name: budget_params[:name])
    user = User.find_by(id: params[:user_id])
    budget.memberships.build(user:, access_level: :admin) if user

    if budget.save
      redirect_to edit_admin_budget_path(budget), success: "Created #{budget.name}"
    else
      render_index(budget, user_id: params[:user_id], status: :unprocessable_content)
    end
  end

  def edit
    render_edit
  end

  def update
    if @budget.update(name: budget_params[:name])
      redirect_to edit_admin_budget_path(@budget), success: "Saved #{@budget.name}"
    else
      render_edit(status: :unprocessable_content)
    end
  end

  private

  def set_budget
    @budget = Budget.find(params[:id])
  end

  def budget_params
    params.permit(:name)
  end

  # Each budget with members_count and admins_count, in one query.
  def budgets_with_counts
    Budget.ordered_by_name
      .left_joins(:memberships)
      .group(:id)
      .select("budgets.*", "COUNT(budget_memberships.id) AS members_count",
              "COUNT(CASE WHEN budget_memberships.access_level = 'admin' THEN 1 END) AS admins_count")
  end

  def render_index(budget, user_id:, status: :ok)
    render Views::Admin::Budgets::Index.new(budgets: budgets_with_counts, budget:, users: User.for_admin_list,
                                            user_id:), status:
  end

  def render_edit(status: :ok)
    render Views::Admin::Budgets::Edit.new(budget: @budget), status:
  end
end
