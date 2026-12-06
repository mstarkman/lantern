# A person who signs in to Lantern. WorkOS owns the account (sign-in,
# passwords); this row is a local copy of the profile, so pages can read
# the name and email without asking WorkOS, and so budgets can belong to it.
#
#   workos_id   the WorkOS user ID ("user_01..."), from the signed-in session
#   email, first_name, last_name
#               copied from WorkOS when the row is created. After that they
#               change only through Lantern's settings page (which pushes the
#               change to WorkOS) or an admin's "Sync WorkOS" (which pulls
#               WorkOS's values down).
#   admin       set only from the Rails console:
#               User.find_by!(email: "...").update!(admin: true)
class User < ApplicationRecord
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :workos_id, presence: true, uniqueness: true
  validates :email, presence: true, uniqueness: true

  # The local user for a WorkOS profile (a Hash with string keys, as the
  # signed-in session holds it), created from that profile the first time
  # it is seen. An existing user is returned unchanged.
  def self.for_workos_profile(profile)
    workos_id = profile.fetch("id")
    find_by(workos_id:) ||
      create!(workos_id:, email: profile.fetch("email"), first_name: profile["first_name"], last_name: profile["last_name"])
  rescue ActiveRecord::RecordNotUnique
    # Two requests created the same user at once; the other one won.
    find_by!(workos_id:)
  end

  def full_name = [ first_name, last_name ].compact_blank.join(" ")
end
