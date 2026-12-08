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

  # The icon files as of ICON_VERSION. If this fails, you changed an icon:
  # bump Components::Logo::ICON_VERSION and the ?v= in every public/*.html,
  # then update these digests (`shasum -a 256 public/icon.svg public/icon.png`).
  ICON_DIGESTS = {
    "2" => {
      "icon.svg" => "a510c2d6863f52ef6ccb496a7bdcd609237467327d0d7f8c3a74064597015737",
      "icon.png" => "7d272ede4ffb93f18d30721ad015220743c379153b92e3156cffd9928eb6c89c"
    }
  }.freeze

  test "the icon files haven't changed without an ICON_VERSION bump" do
    digests = ICON_DIGESTS.fetch(Components::Logo::ICON_VERSION) { flunk "Add ICON_DIGESTS for version #{Components::Logo::ICON_VERSION}" }
    digests.each do |file, digest|
      assert_equal digest, Digest::SHA256.file(Rails.root.join("public", file)).hexdigest,
        "public/#{file} changed: bump Components::Logo::ICON_VERSION, the ?v= in every public/*.html, and ICON_DIGESTS"
    end
  end

  test "icon_path adds the icon version" do
    assert_equal "/icon.svg?v=#{Components::Logo::ICON_VERSION}", Components::Logo.icon_path("icon.svg")
  end

  test "every static error page links the favicon at the current version" do
    pages = Dir[Rails.root.join("public/*.html")]
    assert_not_empty pages
    pages.each do |page|
      html = File.read(page)
      assert_includes html, %(<link rel="icon" href="#{Components::Logo.icon_path("icon.svg")}" type="image/svg+xml">), page
      assert_includes html, %(<link rel="icon" href="#{Components::Logo.icon_path("icon.png")}" type="image/png">), page
    end
  end
end
