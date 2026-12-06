# Pages for admins only (users.admin, set from the Rails console). Anyone
# else gets a 404, so the page doesn't reveal that it exists.
#
#   GET  /admin              show         the admin page
#   POST /admin/workos_sync  sync_workos  queues PullUsersFromWorkosJob
class AdminController < AuthenticatedController
  before_action :require_admin

  def show
    render Views::Admin::Show.new(user_count: User.count)
  end

  def sync_workos
    PullUsersFromWorkosJob.perform_later
    redirect_to admin_path, notice: "Syncing users from WorkOS. It runs in the background and takes a moment."
  end

  private

  def require_admin
    head :not_found unless current_user.admin?
  end
end
