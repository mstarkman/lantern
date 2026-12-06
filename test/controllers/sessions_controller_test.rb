require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "sign-in redirects to AuthKit with the callback URL and a state" do
    get sign_in_url

    location = URI.parse(response.location)
    query = Rack::Utils.parse_query(location.query)
    assert_equal "/auth/callback", location.path
    assert_equal "www.example.com", location.host
    assert_predicate query["state"], :present?
  end

  test "the callback signs the user in and lands on home" do
    sign_in

    assert_equal home_path, path
    assert_equal "sealed:sam", cookies[:wos_session]
    assert_select "h1", "Welcome, Sam"
  end

  test "the callback rejects a state it didn't issue" do
    get sign_in_url
    get auth_callback_url(code: FakeAuthkit::CODE, state: "forged")

    assert_redirected_to root_path
    assert_equal "We couldn't sign you in. Please try again.", flash[:alert]
    assert_predicate cookies[:wos_session], :blank?
  end

  test "the callback rejects a request with no sign-in in progress" do
    get auth_callback_url(code: FakeAuthkit::CODE, state: "anything")

    assert_redirected_to root_path
    assert_predicate cookies[:wos_session], :blank?
  end

  test "the callback reports a code WorkOS rejects" do
    get sign_in_url
    state = Rack::Utils.parse_query(URI.parse(response.location).query)["state"]
    get auth_callback_url(code: "reused-code", state:)

    assert_redirected_to root_path
    assert_predicate flash[:alert], :present?
    assert_predicate cookies[:wos_session], :blank?
  end

  test "the callback reports an error sent back by WorkOS" do
    get sign_in_url
    state = Rack::Utils.parse_query(URI.parse(response.location).query)["state"]
    get auth_callback_url(error: "access_denied", state:)

    assert_redirected_to root_path
    assert_predicate cookies[:wos_session], :blank?
  end

  test "sign-out clears the cookie and goes through WorkOS back to the landing page" do
    sign_in
    delete sign_out_url

    assert_redirected_to root_url
    assert_predicate cookies[:wos_session], :blank?
    get home_url
    assert_redirected_to sign_in_path
  end

  test "sign-out without a session goes to the landing page" do
    delete sign_out_url

    assert_redirected_to root_path
  end
end
