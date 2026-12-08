require "test_helper"

class PhlexIconsInitializerTest < ActiveSupport::TestCase
  # A named component, so `Lucide` resolves through Components::Base the way it
  # does in real components (a Class.new block would look it up in the test class).
  class IconComponent < Components::Base
    def view_template = Lucide::House(class: "size-4")
  end

  test "Lucide is the default icon pack" do
    assert_equal :lucide, PhlexIcons.configuration.default_pack
  end

  test "components can render Lucide icons" do
    assert_includes IconComponent.new.call, "<svg"
  end
end
