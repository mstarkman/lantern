require "test_helper"

class LogoTest < ActionView::TestCase
  test "the mark alone is an image named Lantern" do
    svg = Nokogiri::HTML5.fragment(render(Components::Logo.new)).at_css("svg")
    assert_equal "img", svg["role"]
    assert_equal "Lantern", svg["aria-label"]
    assert_equal "0 0 32 32", svg["viewBox"]
    assert_includes svg["class"], "size-7"
  end

  test "with the wordmark, the text names it and the mark is hidden" do
    html = Nokogiri::HTML5.fragment(render(Components::Logo.new(wordmark: true)))
    assert_equal "Lantern", html.text.strip
    assert_equal "true", html.at_css("svg")["aria-hidden"]
    assert_nil html.at_css("svg")["role"]
  end

  test "the tile follows the theme, so it turns light in dark mode" do
    svg = Nokogiri::HTML5.fragment(render(Components::Logo.new)).at_css("svg")
    assert_includes svg.at_css("rect")["class"], "fill-primary"
    assert_equal "fill-[#f59e0b] dark:fill-[#d97706]", svg.css("path").first["class"]
  end

  test "takes a size class" do
    svg = Nokogiri::HTML5.fragment(render(Components::Logo.new(size: "size-10"))).at_css("svg")
    assert_includes svg["class"], "size-10"
    assert_not_includes svg["class"], "size-7"
  end
end
