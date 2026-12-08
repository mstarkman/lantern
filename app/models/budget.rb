# A budget that one or more users share. Each user's access to it, and their
# access level (normal or admin), is a BudgetMembership.
class Budget < ApplicationRecord
  has_many :memberships, class_name: "BudgetMembership", inverse_of: :budget, dependent: :destroy
  has_many :users, through: :memberships
  has_many :requests, class_name: "BudgetRequest", inverse_of: :budget, dependent: :destroy

  normalizes :name, with: ->(name) { name.squish }

  # Alphabetical by name, ignoring case (SQLite's LOWER folds ASCII letters only).
  scope :ordered_by_name, -> { order(arel_table[:name].lower.asc) }

  validates :name, presence: true, length: { maximum: 100 }
  validate :has_a_member, on: :create

  private

  # Build the first membership alongside the budget
  # (budget.memberships.build(user:, access_level: :admin)) so it never exists
  # without anyone who can open it.
  def has_a_member
    errors.add(:base, "A budget needs at least one member.") if memberships.empty?
  end
end
