require "test_helper"

class IconsTest < ActiveSupport::TestCase
  test "the SVG favicon switches to the white tile in dark mode" do
    svg = Rails.root.join("public/icon.svg").read
    assert_match(/prefers-color-scheme: dark/, svg)
    assert_match(/\.tile \{ fill: #fafafa; \}/, svg)
  end

  test "the SVG favicon is the same drawing and colors as Components::Logo" do
    svg = Rails.root.join("public/icon.svg").read
    assert_includes svg, Components::Logo::FLAME
    assert_includes svg, Components::Logo::CORE
    %w[#171717 #f59e0b #fde68a #fafafa #d97706 #fcd34d].each { |hex| assert_includes svg, hex }
    (Components::Logo::FLAME_FILL + " " + Components::Logo::CORE_FILL).scan(/#\h{6}/).each { |hex| assert_includes svg, hex }
  end

  test "the PNG icon is a 512px square" do
    image = Vips::Image.new_from_file(Rails.root.join("public/icon.png").to_s)
    assert_equal [ 512, 512 ], [ image.width, image.height ]
  end

  test "every static error page links the favicon" do
    pages = Dir[Rails.root.join("public/*.html")]
    assert_not_empty pages
    pages.each do |page|
      html = File.read(page)
      assert_includes html, %(<link rel="icon" href="/icon.svg" type="image/svg+xml">), page
      assert_includes html, %(<link rel="icon" href="/icon.png" type="image/png">), page
    end
  end
end
