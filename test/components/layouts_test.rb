require "test_helper"

class LayoutsTest < ActionDispatch::IntegrationTest
  test "public pages render inside the public layout" do
    get root_url

    assert_select "html[lang=en] head title", "Lantern"
    assert_select "head link[rel=stylesheet][data-turbo-track=reload]"
    assert_select "head script[type=importmap]"
    assert_select "body > header a[href='/']", /Lantern/
    assert_select "body > header a[href='#{sign_in_path}'][data-turbo=false]", "Sign in"
    assert_select "body > main h1"
    assert_select "body > footer", /still being built/
    assert_select "form[action='#{sign_out_path}']", count: 0
  end

  test "the public layout links a signed-in user back into the app" do
    sign_in
    get root_url

    assert_select "body > header a[href='#{home_path}']", "Open Lantern"
    assert_select "a[href='#{sign_in_path}']", count: 0
  end

  test "signed-in pages render inside the authenticated layout" do
    sign_in
    get home_url

    assert_select "html[lang=en] head title", "Home · Lantern"
    assert_select "head script[type=importmap]"
    assert_select "body > header a[href='#{home_path}']", "Lantern"
    assert_select "body > header form[action='#{sign_out_path}'][data-turbo=false] button[type=submit]", "Sign out"
    assert_select "body > main h1", "Welcome, Sam"
    assert_select "body > footer", count: 0
  end

  test "flash messages show in the layout" do
    get auth_callback_url(code: "x", state: "y")
    follow_redirect!

    assert_select "[data-flash=alert]", /couldn't sign you in/
  end
end
