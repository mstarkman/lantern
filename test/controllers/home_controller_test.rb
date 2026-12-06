require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "signed-out visitors are sent to sign in" do
    get home_url
    assert_redirected_to new_session_path
  end

  test "home renders inside the app layout" do
    sign_in_as users(:member)
    get home_url

    assert_response :success
    assert_select "head title", "Home · Lantern"
    assert_select "body > header", /member@markstarkman.com/
    assert_select "body > header form[action='#{session_path}'] input[name=_method][value=delete]"
    assert_select "body > main h1", "Welcome to Lantern"
  end
end
