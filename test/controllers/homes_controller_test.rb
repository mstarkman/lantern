require "test_helper"

class HomesControllerTest < ActionDispatch::IntegrationTest
  test "home is a singular resource served by HomesController" do
    assert_routing({ method: "get", path: "/home" }, { controller: "homes", action: "show" })
  end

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

  test "admins see the invite link in the header" do
    sign_in_as users(:admin)
    get home_url
    assert_select "body > header a[href='#{admin_invitations_path}']", "Invite people"
  end

  test "members don't see the invite link" do
    sign_in_as users(:member)
    get home_url
    assert_select "body > header a[href='#{admin_invitations_path}']", 0
  end
end
