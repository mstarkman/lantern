require "test_helper"

module Lantern
  class TimeZoneTest < ActiveSupport::TestCase
    test "the app runs in US Eastern time" do
      assert_equal "Eastern Time (US & Canada)", Rails.application.config.time_zone
      assert_equal "America/New_York", Time.zone.tzinfo.name
    end

    test "the date follows Eastern time, not UTC" do
      travel_to Time.utc(2027, 1, 1, 3)
      assert_equal Date.new(2026, 12, 31), Date.current
    end
  end
end
