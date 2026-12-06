class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :email_address, presence: true, uniqueness: true,
    format: { with: URI::MailTo::EMAIL_REGEXP }
  validate :password_meets_rules, if: -> { password.present? }

  # Sets a new password. A blank password is rejected (has_secure_password
  # would otherwise ignore it). Returns true if saved.
  def change_password(password:, password_confirmation:)
    if password.blank?
      errors.add(:password, :blank)
      return false
    end

    self.password = password
    self.password_confirmation = password_confirmation
    save
  end

  private
    def password_meets_rules
      errors.add(:password, "must be at least 12 characters") if password.length < 12
      errors.add(:password, "must include an uppercase letter") unless password.match?(/[A-Z]/)
      errors.add(:password, "must include a lowercase letter") unless password.match?(/[a-z]/)
      errors.add(:password, "must include a special character") unless password.match?(/[^A-Za-z0-9]/)
      errors.add(:password, "must include at least 2 digits") if password.count("0-9") < 2
    end
end
