# Gives a user access to a budget. The access level is "normal" or "admin".
# This is a per-budget level, separate from User#admin (which is app-wide).
# Only a budget admin may change access_level: never permit it in params a
# member submits about themselves.
class BudgetMembership < ApplicationRecord
  belongs_to :budget
  belongs_to :user

  enum :access_level, { normal: "normal", admin: "admin" }, default: :normal, validate: true

  validates :user_id, uniqueness: { scope: :budget_id }
end
