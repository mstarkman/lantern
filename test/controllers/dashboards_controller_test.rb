require "test_helper"

class DashboardsControllerTest < ActionDispatch::IntegrationTest
  test "dashboard is a singular resource served by DashboardsController" do
    assert_routing({ method: "get", path: "/dashboard" }, { controller: "dashboards", action: "show" })
  end

  test "/home no longer routes" do
    sign_in_as users(:member)
    get "/home"
    assert_response :not_found
  end

  test "signed-out visitors are sent to sign in" do
    get dashboard_url
    assert_redirected_to new_session_path
  end

  test "dashboard renders inside the app layout" do
    sign_in_as users(:member)
    get dashboard_url

    assert_response :success
    assert_select "head title", "Dashboard · Lantern"
    assert_select "body > header", /member@markstarkman.com/
    assert_select "body > header form[action='#{session_path}'] input[name=_method][value=delete]"
    assert_select "body > main h1", "Dashboard"
  end

  test "admins see the invite link in the header" do
    sign_in_as users(:admin)
    get dashboard_url
    assert_select "body > header a[href='#{admin_invitations_path}']", "Invite people"
  end

  test "members don't see the invite link" do
    sign_in_as users(:member)
    get dashboard_url
    assert_select "body > header a[href='#{admin_invitations_path}']", 0
  end
end
