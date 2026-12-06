class InvitationsMailer < ApplicationMailer
  def invite(user)
    @user = user
    @token = user.generate_token_for(:invitation)
    mail subject: "You're invited to Lantern", to: user.email_address
  end
end
