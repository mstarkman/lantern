# Base class for every page that requires sign-in. ApplicationController
# already requires authentication; this adds the signed-in layout.
#
# Users without a first and last name (accounts made before names existed) are
# sent to Settings until they add one.
#
# Signed-in pages show flash messages as toasts colored by kind (see
# Components::Layouts::App): use success: for something that worked,
# warning: when nothing changed and the user should know why, error: when the
# action was refused, and notice: for neutral information.
class SignedInController < ApplicationController
  layout -> { Components::Layouts::App }
  add_flash_types :success, :warning, :error
  before_action :require_name

  private

  def require_name
    redirect_to edit_settings_path, notice: "Add your name to continue" if Current.user.name_missing?
  end
end
