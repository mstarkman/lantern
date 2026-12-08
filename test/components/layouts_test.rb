require "test_helper"

class LayoutsTest < ActionDispatch::IntegrationTest
  test "public pages render inside the public layout" do
    get root_url

    assert_select "html[lang=en] head title", "Lantern"
    assert_select "head link[rel=stylesheet][data-turbo-track=reload]"
    assert_select "head script[type=importmap]"
    assert_select "body > header a[href='/']", /Lantern/
    assert_select "body > header a[href='/'] svg[aria-hidden=true]"
    assert_select "head link[rel=icon][href='/icon.svg?v=#{Components::Logo::ICON_VERSION}'][type='image/svg+xml']"
    assert_select "head link[rel=icon][href='/icon.png?v=#{Components::Logo::ICON_VERSION}'][type='image/png']"
    assert_select "head link[rel=apple-touch-icon][href='/icon.png?v=#{Components::Logo::ICON_VERSION}']"
    assert_select "body > header nav a[href='/#how-it-works']", "How it works"
    assert_select "body > header nav a[href='#{new_session_path}']", "Sign in"
    assert_select "body > main h1"
    assert_select "body > footer", /still being built/
  end

  test "signed-in visitors see a link into the app on the public layout" do
    sign_in_as users(:member)
    get root_url

    assert_select "body > header nav a[href='#{dashboard_path}']", "Open Lantern"
    assert_select "body > header nav a[href='#{new_session_path}']", false
  end

  test "signed-out pages use the system theme" do
    get root_url
    assert_select "body.system"
  end

  test "signed-in pages use the user's theme, public pages stay on system" do
    sign_in_as users(:member)

    get dashboard_path
    assert_select "body.dark"

    get root_url
    assert_select "body.system"
  end

  test "the stylesheet maps the system theme to the OS dark setting" do
    css = File.read(Rails.root.join("app/assets/tailwind/application.css"))
    assert_match(/prefers-color-scheme: dark/, css)
    assert_match(/\.system/, css)
  end
end
