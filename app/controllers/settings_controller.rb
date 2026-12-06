# The signed-in user's profile: email, first name and last name. Saving
# changes them in Lantern straight away and queues PushUserToWorkosJob to
# make the same change in WorkOS.
#
#   GET   /settings  show
#   PATCH /settings  update
class SettingsController < AuthenticatedController
  def show
    render Views::Settings::Show.new(user: current_user)
  end

  def update
    if current_user.update_profile(profile_params)
      redirect_to settings_path, notice: "Your settings are saved."
    else
      render Views::Settings::Show.new(user: current_user), status: :unprocessable_entity
    end
  end

  private

  def profile_params
    params.expect(user: User::PROFILE_FIELDS)
  end
end
