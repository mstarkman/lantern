# Lets an admin invite people by email and resend pending invitations.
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

  def resend
    user = User.find(params[:id])

    if user.invited?
      user.send_invitation!
      redirect_to admin_invitations_path, notice: "Invitation sent to #{user.email_address}"
    else
      redirect_to admin_invitations_path, alert: "#{user.email_address} has already accepted their invitation."
    end
  end
end
