# The signed-in user's own settings. It edits a separate copy of the user, so a
# failed save doesn't show unsaved values in the layout (which reads Current.user).
class SettingsController < SignedInController
  skip_before_action :require_name
  before_action :set_user

  def edit
    render Views::Settings::Edit.new(user: @user)
  end

  def update
    @user.assign_attributes(settings_params)

    if @user.save(context: :profile)
      redirect_to edit_settings_path, success: "Settings saved"
    else
      render Views::Settings::Edit.new(user: @user), status: :unprocessable_content
    end
  end

  private

  def set_user
    @user = User.find(Current.user.id)
  end

  def settings_params
    params.permit(:first_name, :last_name, :theme)
  end
end
