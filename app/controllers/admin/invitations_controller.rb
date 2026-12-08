# Lets an admin invite people by email, from the form on the Manage users page
# (Admin::UsersController). Admin::Invitations::ResendsController resends
# pending invitations.
class Admin::InvitationsController < Admin::BaseController
  def create
    user = User.invite(params[:email_address].to_s)

    if user.errors.empty?
      redirect_to admin_users_path, success: "Invitation sent to #{user.email_address}"
    else
      render Views::Admin::Users::Index.new(users: User.for_admin_list, invite: user),
        status: :unprocessable_content
    end
  end
end
