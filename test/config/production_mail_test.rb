require "test_helper"

class ProductionMailConfigTest < ActiveSupport::TestCase
  test "production sends email through resend" do
    config = Rails.root.join("config/environments/production.rb").read
    assert_match(/^\s*config\.action_mailer\.delivery_method = :resend$/, config)
  end

  test "production mailer links use the app's https domain" do
    config = Rails.root.join("config/environments/production.rb").read
    assert_match(/^\s*config\.action_mailer\.default_url_options = \{ host: "lantern\.markstarkman\.com", protocol: "https" \}$/, config)
  end
end
