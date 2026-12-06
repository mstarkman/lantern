require "test_helper"

class MailpitConfigTest < ActiveSupport::TestCase
  test "bin/dev starts mailpit" do
    procfile = Rails.root.join("Procfile.dev").read
    assert_match(/^mail: mailpit --smtp 127\.0\.0\.1:1025 --listen 127\.0\.0\.1:8025$/, procfile)
  end

  test "development delivers mail to mailpit over smtp" do
    config = Rails.root.join("config/environments/development.rb").read
    assert_match(/^\s*config\.action_mailer\.delivery_method = :smtp/, config)
    assert_match(/^\s*config\.action_mailer\.smtp_settings = \{ address: "127\.0\.0\.1", port: 1025 \}/, config)
    assert_match(/^\s*config\.action_mailer\.raise_delivery_errors = true/, config)
  end
end
