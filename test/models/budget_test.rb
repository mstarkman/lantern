require "test_helper"

class BudgetTest < ActiveSupport::TestCase
  test "ordered_by_name sorts by name, ignoring case" do
    budgets(:vacation_fund).update!(name: "allowance")
    assert_equal %w[allowance Household], Budget.ordered_by_name.pluck(:name)
  end

  test "creates a budget with its first member" do
    budget = Budget.new(name: "Vacation")
    budget.memberships.build(user: users(:member), access_level: :admin)

    assert_difference [ "Budget.count", "BudgetMembership.count" ], 1 do
      budget.save!
    end
    assert_equal [ users(:member) ], budget.users
    assert budget.memberships.first.admin?
  end

  test "requires at least one member when created" do
    budget = Budget.new(name: "Vacation")

    assert_not budget.valid?
    assert_includes budget.errors[:base], "A budget needs at least one member."
  end

  # valid? misses this (budget_id is nil until the budget is inserted), but the
  # second membership is validated again during the save and fails then.
  test "saving a new budget with the same user twice fails and saves nothing" do
    budget = Budget.new(name: "Vacation")
    2.times { budget.memberships.build(user: users(:member)) }

    assert_no_difference [ "Budget.count", "BudgetMembership.count" ] do
      error = assert_raises(ActiveRecord::RecordInvalid) { budget.save! }
      assert_includes error.message, "Memberships is invalid"
    end
  end

  test "requires a name" do
    budget = Budget.new(name: "   ")
    budget.memberships.build(user: users(:member))

    assert_not budget.valid?
    assert_includes budget.errors[:name], "can't be blank"
  end

  test "limits the name to 100 characters" do
    budget = budgets(:household)
    budget.name = "a" * 101

    assert_not budget.valid?
    assert_includes budget.errors[:name], "is too long (maximum is 100 characters)"
  end

  test "squishes whitespace in the name" do
    assert_equal "Family Budget", Budget.new(name: "  Family   Budget ").name
  end

  test "is shared by every member" do
    assert_equal [ users(:admin), users(:member) ].sort, budgets(:household).users.sort
  end

  test "destroying a budget removes its memberships but not its users" do
    assert_difference "BudgetMembership.count", -2 do
      assert_no_difference "User.count" do
        budgets(:household).destroy!
      end
    end
  end
end
