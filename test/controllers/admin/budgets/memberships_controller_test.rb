require "test_helper"

class Admin::Budgets::MembershipsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @household = budgets(:household)
  end

  test "non-admins get 404 on every action" do
    sign_in_as users(:member)
    membership = budget_memberships(:household_member)

    post admin_budget_memberships_path(@household), params: { user_id: users(:invitee).id }
    assert_response :not_found
    patch admin_budget_membership_path(@household, membership), params: { access_level: "admin" }
    assert_response :not_found
    delete admin_budget_membership_path(@household, membership)
    assert_response :not_found
    assert membership.reload.normal?
  end

  test "adding a person as an admin" do
    sign_in_as users(:admin)
    post admin_budget_memberships_path(@household), params: { user_id: users(:invitee).id, admin: "1" }

    assert @household.memberships.find_by!(user: users(:invitee)).admin?
    assert_redirected_to edit_admin_budget_path(@household)
    follow_redirect!
    assert_select "#flash-success", "Added invitee@example.com as an admin"
  end

  test "adding a person as a member" do
    sign_in_as users(:admin)
    post admin_budget_memberships_path(budgets(:vacation_fund)), params: { user_id: users(:member).id, admin: "0" }

    assert budgets(:vacation_fund).memberships.find_by!(user: users(:member)).normal?
    follow_redirect!
    assert_select "#flash-success", "Added Morgan Member as a member"
  end

  test "adding an unknown user is refused" do
    sign_in_as users(:admin)

    assert_no_difference -> { BudgetMembership.count } do
      post admin_budget_memberships_path(@household), params: { user_id: 0 }
    end
    follow_redirect!
    assert_select "#flash-error", "Choose someone to add"
  end

  test "adding someone who is already a member changes nothing" do
    sign_in_as users(:admin)

    assert_no_difference -> { BudgetMembership.count } do
      post admin_budget_memberships_path(@household), params: { user_id: users(:member).id, admin: "1" }
    end
    assert budget_memberships(:household_member).reload.normal?
    follow_redirect!
    assert_select "#flash-warning", "Morgan Member is already a member"
  end

  test "making a member an admin, and back" do
    sign_in_as users(:admin)
    membership = budget_memberships(:household_member)

    patch admin_budget_membership_path(@household, membership), params: { access_level: "admin" }
    assert membership.reload.admin?
    follow_redirect!
    assert_select "#flash-success", "Morgan Member is now an admin"

    patch admin_budget_membership_path(@household, membership), params: { access_level: "normal" }
    assert membership.reload.normal?
    follow_redirect!
    assert_select "#flash-success", "Morgan Member is now a member"
  end

  test "an unknown access level is refused" do
    sign_in_as users(:admin)
    membership = budget_memberships(:household_member)
    patch admin_budget_membership_path(@household, membership), params: { access_level: "owner" }

    assert membership.reload.normal?
    follow_redirect!
    assert_select "#flash-error", "Access level is not included in the list"
  end

  test "the last admin can't be made a member" do
    sign_in_as users(:admin)
    membership = budget_memberships(:vacation_fund_admin)
    patch admin_budget_membership_path(budgets(:vacation_fund), membership), params: { access_level: "normal" }

    assert membership.reload.admin?
    follow_redirect!
    assert_select "#flash-error", "A budget needs at least one admin."
  end

  test "removing a person" do
    sign_in_as users(:admin)

    assert_difference -> { BudgetMembership.count }, -1 do
      delete admin_budget_membership_path(@household, budget_memberships(:household_member))
    end
    assert_redirected_to edit_admin_budget_path(@household)
    follow_redirect!
    assert_select "#flash-success", "Removed Morgan Member"
  end

  test "the last admin can't be removed" do
    sign_in_as users(:admin)

    assert_no_difference -> { BudgetMembership.count } do
      delete admin_budget_membership_path(budgets(:vacation_fund), budget_memberships(:vacation_fund_admin))
    end
    follow_redirect!
    assert_select "#flash-error", "A budget needs at least one admin."
  end

  test "a membership from another budget is not found" do
    sign_in_as users(:admin)
    patch admin_budget_membership_path(budgets(:vacation_fund), budget_memberships(:household_member)),
      params: { access_level: "admin" }

    assert_response :not_found
    assert budget_memberships(:household_member).reload.normal?
  end
end
