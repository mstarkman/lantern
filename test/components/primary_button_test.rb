require "test_helper"

# Primary buttons and links use the indigo brand fill (--brand-solid), not
# --primary (near-black in light mode, near-white in dark), which stays for
# checkboxes, badges and the logo tile.
class PrimaryButtonTest < ActionView::TestCase
  def classes(component)
    Nokogiri::HTML5.fragment(render(component)).children.first["class"].split
  end

  test "a primary Button uses the indigo brand fill and hover" do
    button = classes(RubyUI::Button.new)
    assert_includes button, "bg-brand-solid"
    assert_includes button, "text-brand-solid-foreground"
    assert_includes button, "hover:bg-brand-solid-hover"
    assert_not_includes button, "bg-primary"
  end

  test "a primary Button's focus ring is a 2px brand ring with a gap, replacing the 1px neutral ring" do
    button = classes(RubyUI::Button.new)
    assert_includes button, "focus-visible:ring-2"
    assert_includes button, "focus-visible:ring-brand"
    assert_includes button, "focus-visible:ring-offset-2"
    assert_includes button, "focus-visible:ring-offset-background"
    assert_not_includes button, "focus-visible:ring-1"
    assert_not_includes button, "focus-visible:ring-ring"
  end

  test "a primary Link uses the indigo brand fill" do
    link = classes(RubyUI::Link.new(href: "/", variant: :primary))
    assert_includes link, "bg-brand-solid"
    assert_includes link, "text-brand-solid-foreground"
    assert_includes link, "hover:bg-brand-solid-hover"
    assert_includes link, "focus-visible:ring-brand"
  end

  test "other variants keep their own colors" do
    assert_not_includes classes(RubyUI::Button.new(variant: :outline)), "bg-brand-solid"
    assert_not_includes classes(RubyUI::Button.new(variant: :destructive)), "bg-brand-solid"
    assert_not_includes classes(RubyUI::Link.new(href: "/")), "bg-brand-solid"
  end

  test "the brand-solid colors are defined for light mode and identically in both dark blocks" do
    css = Rails.root.join("app/assets/tailwind/application.css").read
    # Declaration order in the file: :root, then .dark, then the .system dark block.
    values = css.scan(/--brand-solid(?:-hover|-foreground)?: [^;]+;/)
    assert_equal 9, values.size, "expected the three brand-solid tokens in :root, .dark and .system"
    assert_equal values[3, 3], values[6, 3], ".dark and .system must define the same brand-solid values"
  end
end
