# Lets an admin invite people by email. Admin::Invitations::ResendsController
# resends pending invitations.
class Admin::InvitationsController < Admin::BaseController
  def index
    render Views::Admin::Invitations::Index.new(users: User.order(:email_address), invite: User.new)
  end

  def create
    user = User.invite(params[:email_address].to_s)

    if user.errors.empty?
      redirect_to admin_invitations_path, notice: "Invitation sent to #{user.email_address}"
    else
      render Views::Admin::Invitations::Index.new(users: User.order(:email_address), invite: user),
        status: :unprocessable_content
    end
  end
end
