require "test_helper"

class Admin::BudgetsControllerTest < ActionDispatch::IntegrationTest
  test "signed-out visitors are sent to sign in" do
    get admin_budgets_path
    assert_redirected_to new_session_path
  end

  test "non-admins get 404 on every action" do
    sign_in_as users(:member)
    budget = budgets(:household)

    get admin_budgets_path
    assert_response :not_found
    post admin_budgets_path, params: { name: "Sneaky", user_id: users(:member).id }
    assert_response :not_found
    get edit_admin_budget_path(budget)
    assert_response :not_found
    patch admin_budget_path(budget), params: { name: "Mine" }
    assert_response :not_found
    assert_equal "Household", budget.reload.name
  end

  test "admins see every budget by name with its member count and an edit link" do
    sign_in_as users(:admin)
    get admin_budgets_path

    assert_response :success
    assert_select "head title", "Manage budgets · Lantern"
    names = css_select("tbody tr[data-budget-id] td:first-child").map { |cell| cell.text.strip }
    assert_equal [ "Household", "Vacation fund" ], names
    assert_select "tr[data-budget-id='#{budgets(:household).id}'] td", "2"
    assert_select "tr[data-budget-id='#{budgets(:vacation_fund).id}'] td", "1"
    Budget.find_each { |budget| assert_select "a[href='#{edit_admin_budget_path(budget)}']", "Edit" }
    assert_select "td", text: /No admin/, count: 0
    assert_select "[data-empty-state]", 0
  end

  test "names sort ignoring case" do
    sign_in_as users(:admin)
    budget = Budget.new(name: "apartment")
    budget.memberships.build(user: users(:admin), access_level: :admin)
    budget.save!
    get admin_budgets_path

    names = css_select("tbody tr[data-budget-id] td:first-child").map { |cell| cell.text.strip }
    assert_equal [ "apartment", "Household", "Vacation fund" ], names
  end

  test "the new budget form defaults the first member to the signed-in admin" do
    sign_in_as users(:admin)
    get admin_budgets_path

    assert_select "form[action='#{admin_budgets_path}']" do
      assert_select "input[name=name]"
      assert_select "select[name=user_id] option[selected][value='#{users(:admin).id}']", "Mark Starkman"
      assert_select "select[name=user_id] option[value='#{users(:invitee).id}']", "invitee@example.com"
    end
  end

  test "budgets left without an admin are flagged" do
    second_admin = User.create!(email_address: "second@example.com", first_name: "Sam", last_name: "Second",
                                password: "Foobarbaz!12", admin: true)
    users(:admin).destroy!
    sign_in_as second_admin
    get admin_budgets_path

    assert_select "tr[data-budget-id='#{budgets(:household).id}'] td", /No admin/
    assert_select "tr[data-budget-id='#{budgets(:vacation_fund).id}'] td", /No admin/
    assert_select "tr[data-budget-id='#{budgets(:vacation_fund).id}'] td", "0"
  end

  test "with no budgets, the page says so" do
    Budget.destroy_all
    sign_in_as users(:admin)
    get admin_budgets_path

    assert_select "[data-empty-state] [role=heading]", "No budgets yet"
    assert_select "table", 0
  end

  test "creating a budget makes the first member its admin" do
    sign_in_as users(:admin)

    assert_difference -> { Budget.count }, 1 do
      post admin_budgets_path, params: { name: "Groceries", user_id: users(:member).id }
    end

    budget = Budget.find_by!(name: "Groceries")
    assert_equal [ [ users(:member), "admin" ] ], budget.memberships.map { |m| [ m.user, m.access_level ] }
    assert_redirected_to edit_admin_budget_path(budget)
    follow_redirect!
    assert_select "#flash-success", "Created Groceries"
  end

  test "a blank name is shown as an error" do
    sign_in_as users(:admin)

    assert_no_difference -> { Budget.count } do
      post admin_budgets_path, params: { name: " ", user_id: users(:admin).id }
    end

    assert_response :unprocessable_content
    assert_select "[data-ruby-ui--form-field-target=error]", "Name can't be blank"
  end

  test "an unknown first member is shown as an error" do
    sign_in_as users(:admin)

    assert_no_difference -> { Budget.count } do
      post admin_budgets_path, params: { name: "Groceries", user_id: 0 }
    end

    assert_response :unprocessable_content
    assert_select "[data-ruby-ui--form-field-target=error]", "A budget needs at least one member."
    assert_select "input[name=name][value=Groceries]"
  end

  test "the edit page has the rename form" do
    sign_in_as users(:admin)
    get edit_admin_budget_path(budgets(:household))

    assert_response :success
    assert_select "head title", "Household · Manage budgets · Lantern"
    assert_select "h1", "Household"
    assert_select "form[action='#{admin_budget_path(budgets(:household))}'] input[name=name][value=Household]"
  end

  test "renaming a budget" do
    sign_in_as users(:admin)
    patch admin_budget_path(budgets(:household)), params: { name: "Home" }

    assert_redirected_to edit_admin_budget_path(budgets(:household))
    assert_equal "Home", budgets(:household).reload.name
    follow_redirect!
    assert_select "#flash-success", "Saved Home"
  end

  test "a name that isn't a string is treated as blank" do
    sign_in_as users(:admin)
    patch admin_budget_path(budgets(:household)), params: { name: { x: "y" } }

    assert_response :unprocessable_content
    assert_equal "Household", budgets(:household).reload.name
  end

  test "a blank rename keeps the saved name in the title" do
    sign_in_as users(:admin)
    patch admin_budget_path(budgets(:household)), params: { name: "" }

    assert_response :unprocessable_content
    assert_select "head title", "Household · Manage budgets · Lantern"
    assert_select "h1", "Household"
    assert_select "[data-ruby-ui--form-field-target=error]", "Name can't be blank"
    assert_equal "Household", budgets(:household).reload.name
  end

  test "the edit page lists members with their role and actions" do
    sign_in_as users(:admin)
    get edit_admin_budget_path(budgets(:household))

    admin_row = "tr[data-membership-id='#{budget_memberships(:household_admin).id}']"
    member_row = "tr[data-membership-id='#{budget_memberships(:household_member).id}']"
    assert_select "#{admin_row} td span", "Mark Starkman"
    assert_select "#{admin_row} td", /Admin/
    assert_select "#{member_row} td span", "Morgan Member"
    assert_select "#{member_row} td", /Member/
    assert_select "#{member_row} button", "Make admin"
    assert_select "#{member_row} button", "Remove"
    # Household's only admin can't be demoted or removed.
    assert_select "#{admin_row} button", text: "Make member", count: 0
    assert_select "#{admin_row} button", text: "Remove", count: 0
  end

  test "an admin can be demoted or removed once there's another admin" do
    budget_memberships(:household_member).admin!
    sign_in_as users(:admin)
    get edit_admin_budget_path(budgets(:household))

    admin_row = "tr[data-membership-id='#{budget_memberships(:household_admin).id}']"
    assert_select "#{admin_row} button", "Make member"
    assert_select "#{admin_row} button", "Remove"
  end

  test "members are ordered by last name, then first name, with nameless people last" do
    budgets(:household).memberships.create!(user: users(:invitee))
    sign_in_as users(:admin)
    get edit_admin_budget_path(budgets(:household))

    names = css_select("tr[data-membership-id] td:first-child span.font-medium").map { |cell| cell.text.strip }
    assert_equal [ "Morgan Member", "Mark Starkman", "invitee@example.com" ], names
  end

  test "the add form lists only people who aren't members yet" do
    sign_in_as users(:admin)
    get edit_admin_budget_path(budgets(:vacation_fund))

    assert_select "form[action='#{admin_budget_memberships_path(budgets(:vacation_fund))}']" do
      options = css_select("select[name=user_id] option").map { |option| option.text.strip }
      assert_equal [ "Morgan Member", "invitee@example.com" ], options
      assert_select "input[type=checkbox][name=admin][value='1']"
    end
  end

  test "when everyone is a member, the add form says so" do
    budgets(:household).memberships.create!(user: users(:invitee))
    sign_in_as users(:admin)
    get edit_admin_budget_path(budgets(:household))

    assert_select "p", "Everyone is already a member of this budget."
    assert_select "form[action='#{admin_budget_memberships_path(budgets(:household))}']", 0
  end

  test "the edit page flags a budget with no admin" do
    budgets(:household).memberships.where(user: users(:admin)).delete_all
    sign_in_as users(:admin)
    get edit_admin_budget_path(budgets(:household))

    assert_select "[role=alert]", /This budget has no admin/
    assert_select "[data-empty-state]", 0
  end

  test "the edit page shows an empty state for a budget with no members" do
    budgets(:vacation_fund).memberships.delete_all
    sign_in_as users(:admin)
    get edit_admin_budget_path(budgets(:vacation_fund))

    assert_select "[data-empty-state] [role=heading]", "No one is in this budget"
    assert_select "[role=alert]", text: /This budget has no admin/, count: 0
    assert_select "tr[data-membership-id]", 0
    assert_select "form[action='#{admin_budget_memberships_path(budgets(:vacation_fund))}']"
  end
end
