# Seeds create sign-in users with a known password, so they run in development only.
# A known password must never reach production or test. The seeds are idempotent:
# run `bin/rails db:seed` as often as you like.
return unless Rails.env.development?

# The development sign-in users. Every one gets the same password. `admin: true`
# makes a user an admin; re-seeding never demotes anyone. Re-seeding sets each
# user's name and theme, so users created before those existed get them.
users = [
  { email_address: "me@markstarkman.com", first_name: "Mark", last_name: "Starkman", theme: "system", admin: true },
  { email_address: "member@markstarkman.com", first_name: "Morgan", last_name: "Member", theme: "dark" },
  { email_address: "light@example.com", first_name: "Lee", last_name: "Light", theme: "light" },
  { email_address: "sam@example.com", first_name: "Sam", last_name: "Rivera", theme: "system" }
]
password = "Foobarbaz!12"

users.each do |attributes|
  user = User.find_or_create_by!(email_address: attributes[:email_address]) do |new_user|
    new_user.password = new_user.password_confirmation = password
  end
  user.update!(attributes.slice(:first_name, :last_name, :theme))
  user.update!(admin: true) if attributes[:admin]
end

# A pending invitation, so Manage users shows one. It has no name and a random
# password, and no email is sent: the invitation time is set directly.
invitee = User.find_or_create_by!(email_address: "invitee@example.com") do |new_user|
  new_user.password = new_user.password_confirmation = User.placeholder_password
end
invitee.update_columns(invitation_sent_at: Time.current) if invitee.invitation_sent_at.nil?

# A shared budget: Mark is its admin and Morgan a normal member. Re-seeding
# resets their access levels.
budget = Budget.find_by(name: "Household") ||
  Budget.new(name: "Household").tap do |new_budget|
    new_budget.memberships.build(user: User.find_by!(email_address: "me@markstarkman.com"), access_level: :admin)
    new_budget.save!
  end
{ "me@markstarkman.com" => :admin, "member@markstarkman.com" => :normal }.each do |email_address, access_level|
  membership = budget.memberships.find_or_initialize_by(user: User.find_by!(email_address: email_address))
  membership.update!(access_level: access_level)
end
