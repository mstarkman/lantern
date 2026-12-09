# frozen_string_literal: true

# The Edit request page: the request form, plus a card to delete the request
# behind a confirmation dialog.
class Views::Budgets::Requests::Edit < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def initialize(budget:, request:, months:, amount_input: nil)
    @amount_input = amount_input
    @budget = budget
    @request = request
    @months = months
    super()
  end

  def view_template
    title = @request.title_in_database
    month = @request.month_in_database
    content_for(:title, "#{title} · #{@budget.name} · Lantern")
    render Components::Page.new(title: "Edit request", width: :form,
                                breadcrumbs: [ [ "Dashboard", dashboard_path ], [ @budget.name, budget_path(@budget) ],
                                               [ "Requests", budget_requests_path(@budget, month: month.strftime("%Y-%m")) ], [ "Edit request" ] ]) do
      Card do
        CardContent(class: "pt-6") { render Views::Budgets::Requests::Form.new(budget: @budget, request: @request, months: @months, amount_input: @amount_input) }
      end
      delete_card(title)
    end
  end

  private

  def delete_card(title)
    Card(class: "border-destructive/30") do
      CardHeader do
        CardTitle { "Delete this request" }
        CardDescription { "It's removed for everyone in #{@budget.name}. This can't be undone." }
      end
      CardContent do
        AlertDialog do
          AlertDialogTrigger { Button(variant: :destructive) { "Delete request" } }
          AlertDialogContent do
            AlertDialogHeader do
              AlertDialogTitle { "Delete #{title}?" }
              AlertDialogDescription { "It's removed from #{@budget.name} for everyone. This can't be undone." }
            end
            AlertDialogFooter do
              AlertDialogCancel { "Cancel" }
              RailsForm(action: budget_request_path(@budget, @request), method: :delete) do
                Button(variant: :destructive, type: :submit) { "Delete" }
              end
            end
          end
        end
      end
    end
  end
end
