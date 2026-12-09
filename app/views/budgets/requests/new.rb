# frozen_string_literal: true

# The Add a request page: the request form in a card, under the requests breadcrumb.
class Views::Budgets::Requests::New < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def initialize(budget:, request:, months:, amount_input: nil)
    @amount_input = amount_input
    @budget = budget
    @request = request
    @months = months
    super()
  end

  def view_template
    content_for(:title, "Add a request · #{@budget.name} · Lantern")
    render Components::Page.new(title: "Add a request", width: :form,
                                breadcrumbs: [ [ "Dashboard", dashboard_path ], [ @budget.name, budget_path(@budget) ],
                                               [ "Requests", budget_requests_path(@budget, month: @request.month&.strftime("%Y-%m")) ], [ "Add a request" ] ]) do
      Card do
        CardContent(class: "pt-6") { render Views::Budgets::Requests::Form.new(budget: @budget, request: @request, months: @months, amount_input: @amount_input) }
      end
    end
  end
end
