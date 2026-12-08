require "test_helper"

class LayoutsTest < ActionDispatch::IntegrationTest
  test "public pages render inside the public layout" do
    get root_url

    assert_select "html[lang=en] head title", "Lantern"
    assert_select "head link[rel=stylesheet][data-turbo-track=reload]"
    assert_select "head script[type=importmap]"
    assert_select "body > header a[href='/']", /Lantern/
    assert_select "body > header a[href='/'] svg[aria-hidden=true]"
    assert_select "head link[rel=icon][href='/icon.svg'][type='image/svg+xml']"
    assert_select "body > header nav a[href='/#how-it-works']", "How it works"
    assert_select "body > header nav a[href='#{new_session_path}']", "Sign in"
    assert_select "body > main h1"
    assert_select "body > footer", /still being built/
  end

  test "signed-in visitors see a link into the app on the public layout" do
    sign_in_as users(:member)
    get root_url

    assert_select "body > header nav a[href='#{home_path}']", "Open Lantern"
    assert_select "body > header nav a[href='#{new_session_path}']", false
  end

  test "signed-in pages show the logo in the app header" do
    sign_in_as users(:member)
    get home_url

    assert_select "body > header a[href='#{home_path}']", /Lantern/
    assert_select "body > header a[href='#{home_path}'] svg[aria-hidden=true]"
  end
end
