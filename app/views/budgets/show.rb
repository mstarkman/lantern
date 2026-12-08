# frozen_string_literal: true

# A budget's page. For now it shows only the budget's name: it's where a
# dashboard tile leads, and the budget's requests will appear here later.
class Views::Budgets::Show < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def initialize(budget:)
    @budget = budget
    super()
  end

  def view_template
    content_for(:title, "#{@budget.name} · Lantern")

    render Components::Page.new(title: @budget.name)
  end
end
