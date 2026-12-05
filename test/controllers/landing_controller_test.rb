require "test_helper"

class LandingControllerTest < ActionDispatch::IntegrationTest
  test "root renders the landing page" do
    get root_url

    assert_response :success
    assert_select "h1", /See where your money goes/
    assert_select "#example-budget", /Example data/
    assert_select "#how-it-works h2", "How it works"
  end

  test "example budget flags categories that are over or nearly over" do
    get root_url

    assert_select "[data-category='Fun money']", /\$40 over/
    assert_select "[data-category='Dining out']", /92%/
    assert_match "Dining out is at 92%, Fun money is over budget. Move money from Groceries or Transport", response.body
  end

  test "a fully spent category is not flagged" do
    get root_url

    assert_no_match(/Rent is at/, response.body)
  end
end
