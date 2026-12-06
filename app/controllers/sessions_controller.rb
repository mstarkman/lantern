# Sign-in and sign-out through WorkOS AuthKit. AuthKit hosts the sign-in
# page; Lantern only starts the flow, receives the callback and ends it.
#
#   GET    /auth/login     new      starts sign-in (also WorkOS's "Initiate login URI")
#   GET    /auth/callback  create   WorkOS redirects here with ?code= and ?state=
#   DELETE /auth/logout    destroy  ends the session in Lantern and in WorkOS
class SessionsController < ApplicationController
  def new
    state = SecureRandom.urlsafe_base64(32)
    session[:auth_state] = state
    redirect_to authkit.authorization_url(redirect_uri: auth_callback_url, state:), allow_other_host: true
  end

  def create
    expected_state = session.delete(:auth_state)
    return sign_in_failed(params[:error_description] || params[:error]) if params[:error].present?
    return sign_in_failed("the sign-in link expired") unless valid_state?(expected_state) && params[:code].present?

    sealed_session = authkit.sign_in(code: params[:code])
    reset_session
    write_session_cookie(sealed_session)
    redirect_to home_path
  rescue Lantern::Auth::Authkit::Error => e
    sign_in_failed(e.message)
  end

  def destroy
    logout_url = authkit.logout_url(cookies[SESSION_COOKIE], return_to: root_url)
    cookies.delete(SESSION_COOKIE)
    reset_session
    redirect_to logout_url || root_path, allow_other_host: true
  end

  private

  def valid_state?(expected)
    expected.present? && params[:state].present? &&
      ActiveSupport::SecurityUtils.secure_compare(expected, params[:state].to_s)
  end

  def sign_in_failed(reason)
    Rails.logger.warn("Sign-in failed: #{reason}")
    redirect_to root_path, alert: "We couldn't sign you in. Please try again."
  end
end
