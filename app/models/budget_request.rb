# Something people want to spend money on in a given month of a budget: a
# title, a rich-text description, an amount and whether it's done. Nobody
# approves it. Money is stored only as integer cents (amount_cents); amount
# reads and writes dollars.
class BudgetRequest < ApplicationRecord
  belongs_to :budget
  # Optional only so the request outlives a removed user (the database nulls
  # it, skipping validations). On create or when the requester changes it is
  # required, and on create or whenever the budget or requester changes it
  # must be a member of the budget.
  belongs_to :requested_by, class_name: "User", optional: true

  has_rich_text :description

  normalizes :title, with: ->(title) { title.squish }
  normalizes :month, with: ->(month) { month.beginning_of_month }

  validates :title, presence: true, length: { maximum: 200 }
  validates :month, presence: true
  validates :amount_cents, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :requested_by, presence: true, if: -> { new_record? || will_save_change_to_requested_by_id? }
  validate :requester_is_a_member, if: -> { new_record? || will_save_change_to_budget_id? || will_save_change_to_requested_by_id? }
  validate :month_in_window, if: -> { month && (new_record? || will_save_change_to_month?) }
  validate { errors.add(:amount, @amount_error) if @amount_error }

  # The 1st of each month a request can be added to or moved to: the 6 months
  # before today's month through the next one, oldest first (8 months).
  def self.visible_months(today = Date.current)
    first = today.beginning_of_month.prev_month(6)
    (0..7).map { |offset| first.next_month(offset) }
  end

  def self.month_in_window?(date)
    visible_months.include?(date.beginning_of_month)
  end

  def amount
    amount_cents && BigDecimal(amount_cents) / 100
  end

  # Sets amount_cents from dollars. Values with fractions of a cent or that
  # aren't numbers are validation errors, never rounded.
  def amount=(value)
    dollars = BigDecimal(value.to_s, exception: false)
    if dollars.nil?
      @amount_error = "is not a number"
      self.amount_cents = nil
    elsif ((dollars * 100) % 1).nonzero?
      @amount_error = "can't have fractions of a cent"
    else
      @amount_error = nil
      self.amount_cents = (dollars * 100).to_i
    end
  end

  # A rejected amount= value is a pending error, not saved data, so reloading
  # drops it along with any other unsaved change.
  def reload(*)
    @amount_error = nil
    super
  end

  private

  def month_in_window
    return if self.class.month_in_window?(month)
    months = self.class.visible_months
    errors.add(:month, "must be between #{months.first.strftime("%B %Y")} and #{months.last.strftime("%B %Y")}")
  end

  def requester_is_a_member
    return unless requested_by && budget
    errors.add(:requested_by, "must be a member of the budget") unless budget.memberships.exists?(user: requested_by)
  end
end
