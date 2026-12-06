# Seeds create sign-in users with a known password, so they run in development only.
# A known password must never reach production or test. The seeds are idempotent:
# run `bin/rails db:seed` as often as you like.
return unless Rails.env.development?

# Only the first address is made an admin, and re-seeding never demotes anyone.
%w[ me@markstarkman.com member@markstarkman.com ].each do |email_address|
  user = User.find_or_create_by!(email_address: email_address) do |new_user|
    new_user.password = new_user.password_confirmation = "Foobarbaz!12"
  end
  user.update!(admin: true) if email_address == "me@markstarkman.com"
end
