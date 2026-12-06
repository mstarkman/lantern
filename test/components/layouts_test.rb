require "test_helper"

class LayoutsTest < ActionDispatch::IntegrationTest
  test "public pages render inside the public layout" do
    get root_url

    assert_select "html[lang=en] head title", "Lantern"
    assert_select "head link[rel=stylesheet][data-turbo-track=reload]"
    assert_select "head script[type=importmap]"
    assert_select "body > header a[href='/']", /Lantern/
    assert_select "body > header nav a[href='/#how-it-works']", "How it works"
    assert_select "body > main h1"
    assert_select "body > footer", /still being built/
  end
end
