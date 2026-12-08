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
    assert_select "[data-sidebar=sidebar]"
    assert_select "main h1", "Dashboard"
  end
end
