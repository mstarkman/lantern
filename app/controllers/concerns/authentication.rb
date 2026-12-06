# Who is signed in, from the WorkOS sealed session in the wos_session
# cookie. Included in ApplicationController, so every controller and view
# can call current_user and signed_in?. current_user is the local User whose
# workos_id is the session's user, created from the session's WorkOS profile
# the first time that user signs in (User.for_workos_profile).
module Authentication
  extend ActiveSupport::Concern

  SESSION_COOKIE = :wos_session

  included do
    # The Lantern::Auth::Authkit to use. Tests swap in a fake.
    class_attribute :authkit_override, instance_writer: false
    helper_method :current_user, :signed_in?
  end

  private

  def current_user
    return @current_user if defined?(@current_user)

    result = authkit.authenticate(cookies[SESSION_COOKIE])
    write_session_cookie(result.sealed_session) if result&.sealed_session
    @current_user = result && User.for_workos_profile(result.user)
  end

  def signed_in? = current_user.present?

  def require_sign_in
    redirect_to sign_in_path unless signed_in?
  end

  def authkit
    @authkit ||= authkit_override || Lantern::Auth::Authkit.new
  end

  def write_session_cookie(sealed_session)
    cookies[SESSION_COOKIE] = {
      value: sealed_session,
      httponly: true,
      secure: request.ssl?,
      same_site: :lax,
      expires: 1.year # WorkOS ends the session sooner when it times out
    }
  end
end
