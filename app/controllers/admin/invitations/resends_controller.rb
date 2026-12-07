# Resends a pending invitation with a fresh link. Resending is its own resource
# (POST /admin/invitations/:invitation_id/resend) rather than a custom action on
# Admin::InvitationsController; see app/controllers/CLAUDE.md.
class Admin::Invitations::ResendsController < Admin::BaseController
  def create
    user = User.find(params[:invitation_id])

    if user.invited?
      user.send_invitation!
      redirect_to admin_invitations_path, notice: "Invitation sent to #{user.email_address}"
    else
      redirect_to admin_invitations_path, alert: "#{user.email_address} has already accepted their invitation."
    end
  end
end
