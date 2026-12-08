# Gives a user access to a budget. The access level is "normal" or "admin".
# This is a per-budget level, separate from User#admin (which is app-wide).
# Only a budget admin or an app admin (on Manage budgets) may change
# access_level: never permit it in params a member submits about themselves.
#
# A budget keeps at least one admin: the last admin membership can't be made
# normal or destroyed. Removing a user or destroying the budget is exempt
# (destroyed_by_association), which can leave a budget with no admin; Manage
# budgets flags those.
class BudgetMembership < ApplicationRecord
  LAST_ADMIN_MESSAGE = "A budget needs at least one admin."

  belongs_to :budget
  belongs_to :user

  enum :access_level, { normal: "normal", admin: "admin" }, default: :normal, validate: true

  validates :user_id, uniqueness: { scope: :budget_id }
  validate :keeps_an_admin, on: :update
  before_destroy :keep_an_admin, unless: :destroyed_by_association

  # True when this is the budget's only admin membership.
  def last_admin?
    admin? && no_other_admin?
  end

  private

  def no_other_admin?
    budget.memberships.admin.where.not(id: id).none?
  end

  def keeps_an_admin
    errors.add(:base, LAST_ADMIN_MESSAGE) if access_level_changed?(from: "admin") && no_other_admin?
  end

  def keep_an_admin
    return unless access_level_in_database == "admin" && no_other_admin?

    errors.add(:base, LAST_ADMIN_MESSAGE)
    throw :abort
  end
end
