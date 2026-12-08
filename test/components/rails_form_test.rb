require "test_helper"

class RailsFormTest < ActionView::TestCase
  test "adds the CSRF token and a _method override for delete" do
    html = render(Components::RailsForm.new(action: "/session", method: :delete)) { "" }
    form = Nokogiri::HTML5.fragment(html).at_css("form[action='/session'][method=post]")
    assert form
    assert form.at_css("input[type=hidden][name=authenticity_token]")
    assert_equal "delete", form.at_css("input[type=hidden][name=_method]")["value"]
  end

  test "post forms have no _method input" do
    html = render(Components::RailsForm.new(action: "/session")) { "" }
    assert_nil Nokogiri::HTML5.fragment(html).at_css("input[name=_method]")
  end
end
