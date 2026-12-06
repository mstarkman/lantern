require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "home sends a signed-out visitor to sign in" do
    get home_url

    assert_redirected_to sign_in_path
  end

  test "home greets the signed-in user inside the authenticated layout" do
    sign_in
    get home_url

    assert_response :success
    assert_select "h1", "Welcome, Sam"
    assert_select "header [data-signed-in-as]", "sam@example.com"
    assert_select "form[action='#{sign_out_path}'] input[name=_method][value=delete]"
  end

  test "signing in for the first time creates the local user from the WorkOS profile" do
    users(:sam).destroy

    assert_difference("User.count") { sign_in }
    sam = User.find_by!(workos_id: "user_sam")
    assert_equal [ "sam@example.com", "Sam", "Rivera" ], [ sam.email, sam.first_name, sam.last_name ]
  end

  test "the header shows the local user's email, not the one in the session" do
    users(:sam).update!(email: "sam.rivera@example.com")
    sign_in
    get home_url

    assert_select "header [data-signed-in-as]", "sam.rivera@example.com"
  end

  test "an expired session is refreshed and the new one saved" do
    cookies[:wos_session] = "sealed:expired"
    get home_url

    assert_response :success
    assert_equal "sealed:sam", cookies[:wos_session]
  end

  test "an invalid session counts as signed out" do
    cookies[:wos_session] = "sealed:tampered"
    get home_url

    assert_redirected_to sign_in_path
  end
end
