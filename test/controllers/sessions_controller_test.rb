require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "sign-in page renders the RubyUI form" do
    get new_session_path
    assert_response :success
    assert_select "head title", "Sign in · Lantern"
    assert_select "form[action='#{session_path}'] input[type=email][name=email_address]"
    assert_select "form input[type=password][name=password]"
    assert_select "a[href='#{new_password_path}']", "Forgot password?"
  end

  test "signing in lands on /dashboard" do
    post session_path, params: { email_address: "me@markstarkman.com", password: "Foobarbaz!12" }
    assert_redirected_to dashboard_url
  end

  test "signing in returns to the page that asked for it" do
    get dashboard_path(from: "test")
    assert_redirected_to new_session_path
    post session_path, params: { email_address: "me@markstarkman.com", password: "Foobarbaz!12" }
    assert_redirected_to dashboard_url(from: "test")
  end

  test "a wrong password shows the generic alert" do
    post session_path, params: { email_address: "me@markstarkman.com", password: "wrong" }
    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "[data-flash=alert]", /Try another email address or password/
  end

  test "invited users can't sign in" do
    post session_path, params: { email_address: "invitee@example.com", password: "placeholderAa!12" }
    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "[data-flash=alert]", /Try another email address or password/
  end

  test "signed-in users skip the sign-in page" do
    sign_in_as users(:member)
    get new_session_path
    assert_redirected_to dashboard_path
  end

  test "signing out ends the session" do
    sign_in_as users(:member)
    delete session_path
    assert_redirected_to new_session_path
    get dashboard_path
    assert_redirected_to new_session_path
  end

  test "there is no sign-up route" do
    %w[/sign_up /signup /registrations /users/new /users].each do |path|
      assert_raises(ActionController::RoutingError, path) { Rails.application.routes.recognize_path(path, method: :get) }
    end
  end
end
