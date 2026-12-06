require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "home renders inside the public layout" do
    get home_url

    assert_response :success
    assert_select "head title", "Home · Lantern"
    assert_select "body > header a[href='/']", /Lantern/
    assert_select "body > main h1", "Welcome to Lantern"
  end
end
