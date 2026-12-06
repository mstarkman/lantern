# Seeds create sign-in users with a known password, so they run in development only.
# A known password must never reach production or test. The seeds are idempotent:
# run `bin/rails db:seed` as often as you like.
return unless Rails.env.development?

%w[me@markstarkman.com member@markstarkman.com].each do |email_address|
  User.find_or_create_by!(email_address: email_address) do |user|
    user.password = user.password_confirmation = "Foobarbaz!12"
  end
end
