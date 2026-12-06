# Stands in for Lantern::Auth::Authkit in controller and system tests, so
# they never call WorkOS. test_helper.rb installs it for every test.
#
# Its "sealed sessions" are plain strings:
#   "sealed:sam"      a valid session for USERS["sam"]
#   "sealed:expired"  an expired session that refreshes to "sealed:sam"
# Anything else is not a valid session.
class FakeAuthkit
  USERS = {
    "sam" => { "id" => "user_sam", "email" => "sam@example.com", "first_name" => "Sam", "last_name" => "Rivera" }
  }.freeze
  CODE = "code-for-sam"

  # Skips the hosted sign-in page: goes straight back to the callback, the
  # way WorkOS does after a successful sign-in.
  def authorization_url(redirect_uri:, state:)
    "#{redirect_uri}?#{{ code: CODE, state: }.to_query}"
  end

  def sign_in(code:)
    raise Lantern::Auth::Authkit::Error, "invalid_grant" unless code == CODE

    "sealed:sam"
  end

  def authenticate(sealed_session)
    case sealed_session
    when "sealed:sam" then Lantern::Auth::Authkit::Result.new(user: USERS["sam"], sealed_session: nil)
    when "sealed:expired" then Lantern::Auth::Authkit::Result.new(user: USERS["sam"], sealed_session: "sealed:sam")
    end
  end

  # WorkOS would end the session and then redirect to return_to; skip
  # straight there.
  def logout_url(sealed_session, return_to:)
    return_to if authenticate(sealed_session)
  end
end
