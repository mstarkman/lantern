class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  # Removing a user removes their access to budgets, but not the budgets. It
  # keeps the budget requests they made, with requested_by cleared.
  has_many :budget_memberships, dependent: :destroy
  has_many :budgets, through: :budget_memberships
  has_many :budget_requests, foreign_key: :requested_by_id, inverse_of: :requested_by, dependent: :nullify

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :first_name, :last_name, with: ->(name) { name.squish }

  # The color theme, set in Settings. "system" follows the device's light/dark
  # setting. Layouts::App puts it on <body> as a class (see application.css).
  enum :theme, { light: "light", dark: "dark", system: "system" }, default: :system, validate: true

  validates :email_address, presence: true, uniqueness: true,
    format: { with: URI::MailTo::EMAIL_REGEXP }
  validate :password_meets_rules, unless: -> { password.nil? }
  # Names are required only where a person enters them (Settings, accepting an
  # invitation), so password resets keep working for users who don't have a
  # name yet.
  validates :first_name, :last_name, presence: true, on: :profile

  scope :invited, -> { where.not(invitation_sent_at: nil).where(invitation_accepted_at: nil) }
  scope :active, -> { where(invitation_sent_at: nil).or(where.not(invitation_accepted_at: nil)) }
  # Manage users lists everyone by name. Invited users without a name sort last
  # (SQLite puts NULLs first unless told otherwise).
  scope :for_admin_list, -> {
    order(arel_table[:last_name].asc.nulls_last, arel_table[:first_name].asc.nulls_last, :email_address)
  }

  # The token is tied to invitation_sent_at (to the microsecond, so a resend
  # invalidates older links) and to the password salt (so setting a password
  # makes the link single-use).
  generates_token_for :invitation, expires_in: 7.days do
    [ invitation_sent_at&.iso8601(6), password_salt&.last(10) ]
  end

  # A random password that meets every rule, for users who haven't accepted yet.
  def self.placeholder_password
    "#{SecureRandom.base58(24)}Aa!12"
  end

  # Invites an address, or resends the invitation if it is already invited.
  # Returns the user; the caller checks user.errors.empty?.
  def self.invite(email_address)
    email_address = normalize_value_for(:email_address, email_address)
    user = find_by(email_address: email_address) || new(email_address: email_address)

    if user.new_record?
      user.password = placeholder_password
      begin
        user.send_invitation! if user.valid?
        user
      rescue ActiveRecord::RecordNotUnique
        # A concurrent invite of the same address won the race to the insert.
        already_has_account(email_address)
      end
    elsif user.invited?
      user.send_invitation!
      user
    else
      already_has_account(email_address)
    end
  end

  def self.already_has_account(email_address)
    new(email_address: email_address).tap do |duplicate|
      duplicate.errors.add(:email_address, "already has an account")
    end
  end
  private_class_method :already_has_account

  def name_missing?
    first_name.blank? || last_name.blank?
  end

  # The email stands in for a missing name (the sidebar still renders on the
  # Settings page a nameless user is sent to).
  def full_name
    name_missing? ? email_address : "#{first_name} #{last_name}"
  end

  def initials
    letters = name_missing? ? email_address.first : "#{first_name.first}#{last_name.first}"
    letters.upcase
  end

  def invited?
    invitation_sent_at.present? && invitation_accepted_at.nil?
  end

  # Stamps a new invitation time (which invalidates older links) and emails the link.
  def send_invitation!
    update!(invitation_sent_at: Time.current)
    InvitationsMailer.invite(self).deliver_later
  end

  # Sets the name and password and marks the invitation accepted. Returns true if saved.
  def accept_invitation(first_name:, last_name:, password:, password_confirmation:)
    self.first_name = first_name
    self.last_name = last_name
    self.invitation_accepted_at = Time.current
    change_password(password: password, password_confirmation: password_confirmation, context: :profile).tap do |saved|
      restore_attributes([ :invitation_accepted_at ]) unless saved
    end
  end

  # Sets a new password. A blank password is rejected (has_secure_password
  # would otherwise ignore it). Returns true if saved.
  def change_password(password:, password_confirmation:, context: nil)
    if password.blank?
      errors.add(:password, :blank)
      return false
    end

    self.password = password
    self.password_confirmation = password_confirmation
    save(context: context)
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
