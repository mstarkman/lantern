require "test_helper"

class BudgetRequestTest < ActiveSupport::TestCase
  setup { travel_to Time.zone.local(2026, 12, 8, 12) }

  def build_request(**attrs)
    BudgetRequest.new(budget: budgets(:household), requested_by: users(:member), month: Date.new(2026, 12, 1), title: "Rent", amount_cents: 150000, **attrs)
  end

  test "is valid with every field" do
    assert build_request.valid?
  end

  test "is incomplete by default" do
    assert_not BudgetRequest.new.completed
  end

  test "requires a title" do
    request = build_request(title: "   ")
    assert_not request.valid?
    assert_includes request.errors[:title], "can't be blank"
  end

  test "limits the title to 200 characters" do
    request = build_request(title: "a" * 201)
    assert_not request.valid?
    assert_includes request.errors[:title], "is too long (maximum is 200 characters)"
    assert build_request(title: "a" * 200).valid?
  end

  test "squishes whitespace in the title" do
    assert_equal "Car repair", build_request(title: "  Car   repair ").title
  end

  test "requires a month" do
    request = build_request(month: nil)
    assert_not request.valid?
    assert_includes request.errors[:month], "can't be blank"
  end

  test "stores any day as the first of its month" do
    assert_equal Date.new(2026, 12, 1), build_request(month: Date.new(2026, 12, 15)).month
    assert_equal Date.new(2026, 12, 1), build_request(month: "2026-12-15").month
  end

  test "requires an amount greater than zero" do
    request = build_request(amount_cents: nil)
    assert_not request.valid?
    assert_includes request.errors[:amount_cents], "can't be blank"
    [ 0, -100 ].each do |cents|
      request = build_request(amount_cents: cents)
      assert_not request.valid?
      assert_includes request.errors[:amount_cents], "must be greater than 0"
    end
  end

  test "sets the amount in dollars" do
    request = build_request
    request.amount = "12.34"
    assert_equal 1234, request.amount_cents
    request.amount = 7
    assert_equal 700, request.amount_cents
    request.amount = BigDecimal("0.5")
    assert_equal 50, request.amount_cents
  end

  test "reads the amount in dollars" do
    assert_equal BigDecimal("450"), budget_requests(:groceries).amount
    assert_nil BudgetRequest.new.amount
  end

  test "rejects an amount with fractions of a cent" do
    request = build_request
    request.amount = "12.345"
    assert_not request.valid?
    assert_includes request.errors[:amount], "can't have fractions of a cent"
  end

  test "rejects an amount that isn't a number" do
    [ "abc", "" ].each do |value|
      request = build_request
      assert_nothing_raised { request.amount = value }
      assert_not request.valid?
      assert_includes request.errors[:amount], "is not a number"
    end
  end

  test "has a rich text description" do
    assert_equal "Weekly shop for the month.", budget_requests(:groceries).description.to_plain_text
    request = build_request(description: "<p>Fix the <strong>roof</strong></p>")
    request.save!
    assert_includes request.reload.description.body.to_html, "<strong>roof</strong>"
  end

  test "does not require a description" do
    assert build_request(description: nil).valid?
  end

  test "belongs to a budget" do
    request = build_request(budget: nil)
    assert_not request.valid?
    assert_includes request.errors[:budget], "must exist"
  end

  test "requires a requester when created" do
    request = build_request(requested_by: nil)
    assert_not request.valid?
    assert_includes request.errors[:requested_by], "can't be blank"
  end

  test "requires the requester to be a member of the budget" do
    request = build_request(requested_by: users(:invitee))
    assert_not request.valid?
    assert_includes request.errors[:requested_by], "must be a member of the budget"
  end

  test "is listed under its budget" do
    assert_includes budgets(:household).requests, budget_requests(:groceries)
    assert_includes budgets(:household).requests, budget_requests(:vacation_deposit)
  end

  test "destroying a budget destroys its requests" do
    assert_difference "BudgetRequest.count", -4 do
      budgets(:household).destroy!
    end
  end

  test "can still be updated after its requester is removed" do
    users(:member).destroy!
    request = budget_requests(:groceries).reload
    request.update!(completed: true)
    assert request.reload.completed
  end

  test "checks the requester again when the request moves to another budget" do
    vacation = Budget.new(name: "Vacation")
    vacation.memberships.build(user: users(:admin), access_level: :admin)
    vacation.save!
    request = budget_requests(:groceries)
    request.budget = vacation

    assert_not request.valid?
    assert_includes request.errors[:requested_by], "must be a member of the budget"
  end

  test "checks the requester again when it changes" do
    request = budget_requests(:groceries)
    request.requested_by = users(:invitee)

    assert_not request.valid?
    assert_includes request.errors[:requested_by], "must be a member of the budget"
  end

  test "reloading clears a rejected amount" do
    request = budget_requests(:groceries)
    request.amount = "abc"
    request.reload

    assert request.valid?
    assert_equal 45000, request.amount_cents
  end

  test "can't have its requester cleared by hand" do
    request = budget_requests(:groceries)
    request.requested_by = nil

    assert_not request.valid?
    assert_includes request.errors[:requested_by], "can't be blank"
  end

  test "visible_months is six months back through next month" do
    months = BudgetRequest.visible_months
    assert_equal (Date.new(2026, 6, 1)..Date.new(2027, 1, 1)).select { _1.day == 1 }, months
    assert_equal 8, months.size
  end

  test "a new request's month must be in the window" do
    request = build_request(month: Date.new(2026, 5, 1))
    assert_not request.valid?
    assert_includes request.errors.full_messages, "Month must be between June 2026 and January 2027"
    assert build_request(month: Date.new(2027, 1, 15)).valid?
  end

  test "a request whose month left the window can still be edited" do
    travel_to Time.zone.local(2027, 8, 1)
    assert budget_requests(:groceries).update(title: "Food")
  end

  test "moving a request to a month outside the window is refused" do
    assert_not budget_requests(:groceries).update(month: Date.new(2027, 3, 1))
  end
end
