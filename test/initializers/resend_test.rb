require "test_helper"

class ResendInitializerTest < ActiveSupport::TestCase
  test "the resend gem registers its Action Mailer delivery method" do
    assert_includes ActionMailer::Base.delivery_methods.keys, :resend
  end

  test "the resend API key comes from the resend.api_key credential" do
    credentials = Rails.application.credentials
    original_key = Resend.api_key
    credentials.define_singleton_method(:dig) { |*keys| keys == %i[resend api_key] ? "re_test_key" : super(*keys) }

    load Rails.root.join("config/initializers/resend.rb")

    assert_equal "re_test_key", Resend.api_key
  ensure
    credentials.singleton_class.remove_method(:dig)
    Resend.api_key = original_key
  end
end
