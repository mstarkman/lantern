require "test_helper"

class BudgetMembershipTest < ActiveSupport::TestCase
  test "access level defaults to normal" do
    membership = BudgetMembership.new(budget: budgets(:household), user: users(:invitee))

    assert membership.normal?
    assert membership.valid?
  end

  test "access level is normal or admin" do
    assert budget_memberships(:household_admin).admin?
    assert budget_memberships(:household_member).normal?
  end

  test "rejects an unknown access level" do
    membership = BudgetMembership.new(budget: budgets(:household), user: users(:invitee), access_level: "owner")

    assert_not membership.valid?
    assert_includes membership.errors[:access_level], "is not included in the list"
  end

  test "changes the access level" do
    membership = budget_memberships(:household_member)
    membership.admin!

    assert membership.reload.admin?
  end

  test "a user can belong to a budget only once" do
    duplicate = BudgetMembership.new(budget: budgets(:household), user: users(:member), access_level: :admin)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:user_id], "has already been taken"
  end

  test "the database rejects a duplicate membership" do
    assert_raises ActiveRecord::RecordNotUnique do
      BudgetMembership.insert!({ budget_id: budgets(:household).id, user_id: users(:member).id, access_level: "normal" })
    end
  end

  test "the database rejects a missing access level" do
    assert_raises ActiveRecord::NotNullViolation do
      BudgetMembership.insert!({ budget_id: budgets(:household).id, user_id: users(:invitee).id, access_level: nil })
    end
  end

  test "requires a budget and a user" do
    membership = BudgetMembership.new

    assert_not membership.valid?
    assert_includes membership.errors[:budget], "must exist"
    assert_includes membership.errors[:user], "must exist"
  end

  test "the per-budget admin level is separate from the app-wide admin flag" do
    budget_memberships(:household_member).admin!

    assert_not users(:member).reload.admin?
  end

  test "the last admin can't be made normal" do
    membership = budget_memberships(:vacation_fund_admin)

    assert_not membership.update(access_level: :normal)
    assert_includes membership.errors[:base], "A budget needs at least one admin."
    assert membership.reload.admin?
  end

  test "an admin can be made normal when another admin exists" do
    budget_memberships(:household_member).admin!

    assert budget_memberships(:household_admin).update(access_level: :normal)
  end

  test "the last admin can't be removed" do
    membership = budget_memberships(:vacation_fund_admin)

    assert_not membership.destroy
    assert_includes membership.errors[:base], "A budget needs at least one admin."
    assert BudgetMembership.exists?(membership.id)
  end

  test "a normal member can be removed" do
    assert budget_memberships(:household_member).destroy
  end

  test "removing a user who is a budget's only admin still removes their memberships" do
    users(:admin).destroy!

    assert_empty BudgetMembership.where(user_id: users(:admin).id)
  end

  test "destroying a budget removes its last admin" do
    assert_difference -> { BudgetMembership.count }, -1 do
      budgets(:vacation_fund).destroy!
    end
  end

  test "last_admin? is true only for a budget's only admin" do
    assert budget_memberships(:vacation_fund_admin).last_admin?
    assert budget_memberships(:household_admin).last_admin?
    assert_not budget_memberships(:household_member).last_admin?

    budget_memberships(:household_member).admin!
    assert_not budget_memberships(:household_admin).last_admin?
  end
end
