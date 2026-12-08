require "test_helper"

# The sidebar on every signed-in page (Components::AppSidebar in Layouts::App).
# The 1.6.0 Sidebar renders its content twice (a mobile Sheet copy and the
# desktop copy), so these assertions are scoped to the desktop copy.
class AppSidebarTest < ActionDispatch::IntegrationTest
  DESKTOP = "[data-sidebar=sidebar]:not([data-mobile])".freeze

  test "the dashboard link is at the top and marked active on the dashboard" do
    sign_in_as users(:member)
    get dashboard_path

    assert_select "#{DESKTOP} a[href='#{dashboard_path}'][data-active=true]", /Dashboard/
  end

  test "the footer shows the user's avatar initials, name and email" do
    sign_in_as users(:member)
    get dashboard_path

    assert_select "#{DESKTOP} [data-sidebar=footer]" do
      assert_select "[data-ruby-ui--avatar-target=fallback]", "MM"
      assert_select "span", "Morgan Member"
      assert_select "span", "member@markstarkman.com"
    end
  end

  test "the name menu has settings and sign out" do
    sign_in_as users(:member)
    get dashboard_path

    assert_select "#{DESKTOP} [data-sidebar=footer]" do
      assert_select "a[href='#{edit_settings_path}']", /Settings/
      assert_select "form[action='#{session_path}'] input[name=_method][value=delete]"
      assert_select "a", text: /Manage users/, count: 0
      assert_select "a", text: /Manage budgets/, count: 0
    end
  end

  test "admins also get manage users and manage budgets" do
    sign_in_as users(:admin)
    get dashboard_path

    assert_select "#{DESKTOP} [data-sidebar=footer] a[href='#{admin_users_path}']", /Manage users/
    assert_select "#{DESKTOP} [data-sidebar=footer] a[href='#{admin_budgets_path}']", /Manage budgets/
  end

  test "the old header is gone" do
    sign_in_as users(:member)
    get dashboard_path

    assert_select "body > header", 0
  end

  test "a nameless user's settings page renders the sidebar with their email" do
    users(:member).update_columns(first_name: nil)
    sign_in_as users(:member)
    get edit_settings_path

    assert_response :success
    assert_select "#{DESKTOP} [data-sidebar=footer]" do
      assert_select "[data-ruby-ui--avatar-target=fallback]", "M"
      assert_select "span", text: "member@markstarkman.com", count: 1
    end
  end

  test "a failed settings save keeps the saved name in the sidebar" do
    sign_in_as users(:member)
    patch settings_path, params: { first_name: "", last_name: "Member" }

    assert_response :unprocessable_content
    assert_select "#{DESKTOP} [data-sidebar=footer] span", "Morgan Member"
  end

  test "the header shows the logo and wordmark, linking to the dashboard" do
    sign_in_as users(:member)
    get dashboard_path

    assert_select "#{DESKTOP} [data-sidebar=header] a[href='#{dashboard_path}']", /Lantern/ do
      assert_select "svg[aria-hidden=true]"
    end
  end

  test "the mobile top bar shows the logo beside the trigger" do
    sign_in_as users(:member)
    get dashboard_path

    assert_select "div.md\\:hidden a[href='#{dashboard_path}'] svg[role=img][aria-label=Lantern]"
  end
end
