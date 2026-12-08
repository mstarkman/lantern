require "test_helper"

class SettingsControllerTest < ActionDispatch::IntegrationTest
  test "settings is a singular resource served by SettingsController" do
    assert_routing({ method: "get", path: "/settings/edit" }, { controller: "settings", action: "edit" })
    assert_routing({ method: "patch", path: "/settings" }, { controller: "settings", action: "update" })
  end

  test "signed-out visitors are sent to sign in" do
    get edit_settings_path
    assert_redirected_to new_session_path
  end

  test "edit shows the name form" do
    sign_in_as users(:member)
    get edit_settings_path
    assert_response :success
    assert_select "head title", "Settings · Lantern"
    assert_select "input[name=first_name][value=Morgan]"
    assert_select "input[name=last_name][value=Member]"
    assert_select "[data-name-required]", false
  end

  test "update saves names" do
    sign_in_as users(:member)
    patch settings_path, params: { first_name: "Mo", last_name: "Member" }
    assert_redirected_to edit_settings_path
    follow_redirect!
    assert_select "#flash-success[data-variant=success]", "Settings saved"
    assert_equal "Mo Member", users(:member).reload.full_name
  end

  test "blank names re-render with an error" do
    sign_in_as users(:member)
    patch settings_path, params: { first_name: " ", last_name: "Member" }
    assert_response :unprocessable_content
    assert_select "[data-ruby-ui--form-field-target=error]", /can't be blank/
    assert_equal "Morgan", users(:member).reload.first_name
  end

  test "admin can't be set through settings" do
    sign_in_as users(:member)
    patch settings_path, params: { first_name: "Morgan", last_name: "Member", admin: true }
    assert_not users(:member).reload.admin?
  end

  test "nameless users are sent to settings" do
    users(:member).update_columns(first_name: nil)
    sign_in_as users(:member)
    get dashboard_path
    assert_redirected_to edit_settings_path
    follow_redirect!
    assert_select "#flash-notice[data-variant=info]", "Add your name to continue"
    assert_select "[data-name-required]", "Add your first and last name to start using Lantern."

    get edit_settings_path
    assert_response :success
  end

  test "nameless admins are sent to settings from admin pages" do
    users(:admin).update_columns(first_name: nil)
    sign_in_as users(:admin)
    get admin_users_path
    assert_redirected_to edit_settings_path
  end

  test "nameless non-admins get a 404 on admin pages, not a redirect" do
    users(:member).update_columns(first_name: nil)
    sign_in_as users(:member)
    get admin_users_path
    assert_response :not_found
  end

  test "sign out still works without a name" do
    users(:member).update_columns(first_name: nil)
    sign_in_as users(:member)
    delete session_path
    assert_redirected_to new_session_path
  end

  test "the theme can be changed and applies to the next page" do
    sign_in_as users(:member)
    patch settings_path, params: { first_name: "Morgan", last_name: "Member", theme: "light" }

    assert_equal "light", users(:member).reload.theme
    follow_redirect!
    assert_select "body.light"
  end

  test "the edit page offers three themes with the saved one checked" do
    sign_in_as users(:member)
    get edit_settings_path

    assert_select "input[type=radio][name=theme]", 3
    assert_select "input[type=radio][name=theme][value=dark][checked]"
  end

  test "an unknown theme is rejected" do
    sign_in_as users(:member)
    patch settings_path, params: { first_name: "Morgan", last_name: "Member", theme: "blue" }

    assert_response :unprocessable_content
    assert_equal "dark", users(:member).reload.theme
  end
end
