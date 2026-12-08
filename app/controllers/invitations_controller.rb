class InvitationsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user_by_token

  def edit
    render Views::Invitations::Edit.new(token: params[:token], user: @user)
  end

  def update
    if @user.accept_invitation(first_name: params[:first_name].to_s, last_name: params[:last_name].to_s,
                               password: params[:password], password_confirmation: params[:password_confirmation])
      start_new_session_for(@user)
      redirect_to dashboard_path
    else
      render Views::Invitations::Edit.new(token: params[:token], user: @user), status: :unprocessable_content
    end
  end

  private

  def set_user_by_token
    @user = User.find_by_token_for(:invitation, params[:token])
    if @user.nil? || !@user.invited?
      redirect_to new_session_path, alert: "That invitation link has expired or was already used. Ask for a new one."
    end
  end
end
