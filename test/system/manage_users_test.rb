require "application_system_test_case"

class ManageUsersTest < ApplicationSystemTestCase
  test "remove a user after confirming" do
    sign_in_through_form "me@markstarkman.com"
    assert_current_path dashboard_path
    visit admin_users_path
    row = "tr[data-user-id='#{users(:member).id}']"

    within(row) { click_on "Remove" }
    assert_text "Remove Morgan Member?"
    click_on "Cancel"
    assert_no_text "Remove Morgan Member?"
    assert_selector row

    within(row) { click_on "Remove" }
    within("[role=alertdialog]") { click_on "Remove" }

    assert_text "Removed Morgan Member"
    assert_no_selector row
  end

  # Manage users is a centered max-w-4xl column (896px less 48px of padding):
  # the invite card and the table both fill it.
  test "the invite form and users table are centered" do
    sign_in_through_form "me@markstarkman.com"
    assert_current_path dashboard_path
    visit admin_users_path
    assert_text "Invite someone"
    main = evaluate_script("document.querySelector('main').getBoundingClientRect().toJSON()")
    center = main["left"] + main["width"] / 2
    [ find("main .rounded-xl", text: "Invite someone"), find("main table") ].each do |element|
      box = evaluate_script("arguments[0].getBoundingClientRect().toJSON()", element)
      assert_equal 848, box["width"].round
      assert_in_delta center, box["left"] + box["width"] / 2, 1
    end
  end
end
