# The admin's Manage users page: everyone with an account or a pending
# invitation, and the form to invite someone new.
class Admin::UsersController < Admin::BaseController
  def index
    render Views::Admin::Users::Index.new(users: User.for_admin_list, invite: User.new)
  end
end
