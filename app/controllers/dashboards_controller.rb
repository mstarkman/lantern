# The signed-in dashboard: a tile for each budget the user belongs to. It
# requires sign-in (see SignedInController).
class DashboardsController < SignedInController
  def show
    memberships = Current.user.budget_memberships.includes(:budget).order(Budget.arel_table[:name].asc)
    render Views::Dashboards::Show.new(memberships:)
  end
end
