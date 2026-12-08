require "test_helper"

class SeedsTest < ActiveSupport::TestCase
  test "seeds create no users outside development" do
    assert_no_difference("User.count") { load Rails.root.join("db/seeds.rb") }
  end
end
