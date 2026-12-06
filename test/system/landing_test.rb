require "application_system_test_case"

class LandingTest < ApplicationSystemTestCase
  test "switching the example budget between spending and plan" do
    visit root_url

    assert_text "See where your money goes."
    assert_selector "[data-state=active]", text: "Spending"
    assert_text "Fun money"
    assert_no_text "Left to assign"

    click_on "Plan"
    assert_selector "[data-state=active]", text: "Plan"
    assert_text "Left to assign"
    assert_text "$1,150"
    assert_no_text "Heads up"

    click_on "Spending"
    assert_text "Heads up"
  end
end
