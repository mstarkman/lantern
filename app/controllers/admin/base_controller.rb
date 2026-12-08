# Base class for admin-only pages. Non-admins get a 404 so the pages don't
# reveal that they exist. The admin check runs before SignedInController's
# name gate, so a nameless non-admin gets the same 404 (not a redirect to
# Settings) and can't tell real admin URLs from made-up ones.
class Admin::BaseController < SignedInController
  skip_before_action :require_name
  before_action :require_admin
  before_action :require_name

  private

  def require_admin
    head :not_found unless Current.user.admin?
  end
end
