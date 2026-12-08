# Base class for admin-only pages. Non-admins get a 404 so the pages don't
# reveal that they exist.
class Admin::BaseController < SignedInController
  before_action :require_admin

  private

  def require_admin
    head :not_found unless Current.user.admin?
  end
end
