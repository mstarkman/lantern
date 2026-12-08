# Seeds create sign-in users with a known password, so they run in development only.
# A known password must never reach production or test. The seeds are idempotent:
# run `bin/rails db:seed` as often as you like.
return unless Rails.env.development?

# The development sign-in users. Every one gets the same password. `admin: true`
# makes a user an admin; re-seeding never demotes anyone.
users = [
  { email_address: "me@markstarkman.com", admin: true },
  { email_address: "member@markstarkman.com" }
]
password = "Foobarbaz!12"

users.each do |attributes|
  user = User.find_or_create_by!(email_address: attributes[:email_address]) do |new_user|
    new_user.password = new_user.password_confirmation = password
  end
  user.update!(admin: true) if attributes[:admin]
end
