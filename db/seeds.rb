# Seeds create sign-in users with a known password, so they run in development only.
# A known password must never reach production or test. The seeds are idempotent:
# run `bin/rails db:seed` as often as you like.
return unless Rails.env.development?

{ "me@markstarkman.com" => true, "member@markstarkman.com" => false }.each do |email_address, admin|
  user = User.find_or_create_by!(email_address: email_address) do |new_user|
    new_user.password = new_user.password_confirmation = "Foobarbaz!12"
  end
  user.update!(admin: admin)
end
