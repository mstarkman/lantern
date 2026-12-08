# The signed-in dashboard. It requires sign-in (see SignedInController).
class DashboardsController < SignedInController
  def show
    render Views::Dashboards::Show.new
  end
end
