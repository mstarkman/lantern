require "test_helper"

class EmptyStateTest < ActionView::TestCase
  def empty_state(**options, &block)
    component = Components::EmptyState.new(icon: :wallet, title: "No budgets yet", description: "Nothing here.", **options)
    Nokogiri::HTML5.fragment(render(component, &block)).at_css("[data-empty-state]")
  end

  test "renders the title as a level-2 heading and the description" do
    html = empty_state
    heading = html.at_css("[role=heading]")
    assert_equal "No budgets yet", heading.text
    assert_equal "2", heading["aria-level"]
    assert_includes html.text, "Nothing here."
  end

  test "draws the icon, hidden from screen readers" do
    assert empty_state.at_css("[aria-hidden=true] svg")
  end

  test "renders the block as its actions" do
    html = empty_state { "Create a budget" }
    assert_includes html.at_css("[data-slot=empty-content]").text, "Create a budget"
  end

  test "has no actions without a block" do
    assert_nil empty_state.at_css("[data-slot=empty-content]")
  end

  test "is outlined by default and plain inside a card" do
    outlined = empty_state["class"].split
    assert_includes outlined, "border"
    assert_includes outlined, "border-dashed"
    assert_includes outlined, "rounded-xl"
    assert_not_includes outlined, "rounded-3xl"
    assert_includes empty_state(bordered: false)["class"].split, "border-0"
  end

  test "rejects an unknown icon" do
    assert_raises(NameError) { Components::EmptyState.new(icon: :no_such_icon, title: "x", description: "y") }
  end
end
