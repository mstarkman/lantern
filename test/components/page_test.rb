require "test_helper"

class PageTest < ActionView::TestCase
  def page_html(**options)
    Nokogiri::HTML5.fragment(render(Components::Page.new(title: "Settings", **options)) { "Body" }).at_css("div")
  end

  test "renders the title as the heading, then the block" do
    html = page_html
    assert_equal "Settings", html.at_css("h1").text
    assert_includes html.text, "Body"
  end

  test "is a centered column that fills its width up to the max" do
    classes = page_html["class"].split
    assert_includes classes, "mx-auto"
    assert_includes classes, "w-full"
  end

  test "is wide by default" do
    assert_includes page_html["class"].split, "max-w-6xl"
  end

  test "takes the form and table widths" do
    assert_includes page_html(width: :form)["class"].split, "max-w-2xl"
    assert_includes page_html(width: :table)["class"].split, "max-w-4xl"
  end

  test "rejects an unknown width" do
    assert_raises(KeyError) { Components::Page.new(title: "Settings", width: :huge) }
  end

  test "shows breadcrumbs above the title, the last one as the current page" do
    html = page_html(breadcrumbs: [ [ "Dashboard", "/dashboard" ], [ "Household" ] ])
    assert_equal "Dashboard", html.at_css("nav[aria-label=breadcrumb] a[href='/dashboard']").text.strip
    assert_equal "Household", html.at_css("[aria-current=page]").text.strip
  end

  test "has no breadcrumbs by default" do
    assert_nil page_html.at_css("nav[aria-label=breadcrumb]")
  end
end
