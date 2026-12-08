# The signed-in dashboard: a tile for each budget the user belongs to. It
# requires sign-in (see SignedInController).
class DashboardsController < SignedInController
  def show
    render Views::Dashboards::Show.new(
      budgets: Current.user.budgets.ordered_by_name,
      admin_budget_ids: Current.user.budget_memberships.admin.pluck(:budget_id)
    )
  end
end
