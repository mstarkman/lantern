# The admin's Manage users page: everyone with an account or a pending
# invitation, the form to invite someone new, and editing or removing a user.
class Admin::UsersController < Admin::BaseController
  before_action :set_user, only: %i[edit update destroy]

  def index
    render Views::Admin::Users::Index.new(users: User.for_admin_list, invite: User.new)
  end

  def edit
    render Views::Admin::Users::Edit.new(user: @user)
  end

  def update
    saved = @user.invited? ? update_invited_user : update_active_user

    if saved
      redirect_to admin_users_path, success: "Saved #{@user.full_name}"
    else
      render Views::Admin::Users::Edit.new(user: @user), status: :unprocessable_content
    end
  end

  # Removing a user deletes the account, its sessions (signing them out) and its
  # budget access (BudgetMembership rows). Their budgets stay.
  # Admins can't remove themselves, so there's always at least one admin.
  def destroy
    if @user == Current.user
      redirect_to admin_users_path, error: "You can't remove yourself"
    else
      @user.destroy!
      redirect_to admin_users_path, success: "Removed #{@user.full_name}"
    end
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  # Active users must keep a first and last name (the :profile context).
  def update_active_user
    @user.assign_attributes(user_params)
    @user.save(context: :profile)
  end

  # Invited users have no name yet (they enter it when they accept), so only
  # their email can change. A new email gets a fresh invitation, which also
  # invalidates the link sent to the old address.
  def update_invited_user
    @user.email_address = user_params[:email_address]
    return true unless @user.email_address_changed?

    # One save writes the new address and a new invitation time (which
    # invalidates older links). The email is enqueued only after that save has
    # committed: the job queue is a separate database in production, so a job
    # enqueued inside a transaction could run before the change is visible.
    @user.invitation_sent_at = Time.current
    return false unless @user.save

    InvitationsMailer.invite(@user).deliver_later
    true
  end

  # Never :admin: admins are made from the console only (see CLAUDE.md).
  def user_params
    params.permit(:first_name, :last_name, :email_address)
  end
end
