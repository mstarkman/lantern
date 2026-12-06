require "test_helper"

class SettingsControllerTest < ActionDispatch::IntegrationTest
  test "settings sends a signed-out visitor to sign in" do
    get settings_url
    assert_redirected_to sign_in_path

    patch settings_url, params: { user: { first_name: "Mallory" } }
    assert_redirected_to sign_in_path
    assert_equal "Sam", users(:sam).reload.first_name
  end

  test "settings shows the signed-in user's profile in a form" do
    sign_in
    get settings_url

    assert_response :success
    assert_select "title", "Settings · Lantern"
    assert_select "form[action='#{settings_path}'] input[name=_method][value=patch]"
    assert_select "input[name='user[first_name]'][value=Sam]"
    assert_select "input[name='user[last_name]'][value=Rivera]"
    assert_select "input[name='user[email]'][type=email][value='sam@example.com']"
    assert_select "header a[href='#{settings_path}']", "Settings"
  end

  test "saving changes the user here and queues the change for WorkOS" do
    sign_in

    assert_enqueued_with(job: PushUserToWorkosJob, args: [ users(:sam) ]) do
      patch settings_url, params: { user: { first_name: "Samantha", last_name: "Rivera-Lee", email: "Sam.Rivera@Example.com" } }
    end

    assert_redirected_to settings_path
    follow_redirect!
    assert_select "[data-flash=notice]", "Your settings are saved."
    sam = users(:sam).reload
    assert_equal [ "Samantha", "Rivera-Lee", "sam.rivera@example.com" ], [ sam.first_name, sam.last_name, sam.email ]
  end

  test "saving without changes queues nothing" do
    sign_in

    assert_no_enqueued_jobs do
      patch settings_url, params: { user: { first_name: "Sam", last_name: "Rivera", email: "sam@example.com" } }
    end
    assert_redirected_to settings_path
  end

  test "invalid changes are shown with their errors and neither saved nor queued" do
    sign_in

    assert_no_enqueued_jobs do
      patch settings_url, params: { user: { first_name: "", last_name: "Rivera", email: "not-an-email" } }
    end

    assert_response :unprocessable_entity
    assert_select "input[name='user[first_name]'][aria-invalid=true]"
    assert_select "[data-ruby-ui--form-field-target=error]", /First name can't be blank/
    assert_select "[data-ruby-ui--form-field-target=error]", /Email is invalid/
    assert_equal "Sam", users(:sam).reload.first_name
  end

  test "admin can't be set from the settings form" do
    sign_in
    patch settings_url, params: { user: { first_name: "Sam", last_name: "Rivera", email: "sam@example.com", admin: "1" } }

    assert_not users(:sam).reload.admin?
  end
end
