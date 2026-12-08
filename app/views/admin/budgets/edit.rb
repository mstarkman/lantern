# frozen_string_literal: true

# Admin page: one budget. Rename it, and (Admin::Budgets::MembershipsController)
# add people, switch them between member and admin, and remove them.
class Views::Admin::Budgets::Edit < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def initialize(budget:)
    @budget = budget
    super()
  end

  def view_template
    # After a failed rename, keep showing the saved name.
    saved_name = @budget.name_in_database
    content_for(:title, "#{saved_name} · Manage budgets · Lantern")

    render Components::Page.new(title: saved_name, width: :table) do
      Link(href: admin_budgets_path, variant: :link, class: "px-0") { "← All budgets" }
      name_card
    end
  end

  private

  def name_card
    Card do
      CardHeader { CardTitle { "Budget name" } }
      CardContent do
        RailsForm(action: admin_budget_path(@budget), method: :patch, class: "space-y-6") do
          FormField do
            FormFieldLabel(for: "name") { "Name" }
            Input(type: :text, id: "name", name: "name", required: true, maxlength: 100,
                  autocomplete: "off", value: @budget.name)
            FormFieldError { @budget.errors.full_messages_for(:name).to_sentence }
          end
          Button(type: :submit) { "Save" }
        end
      end
    end
  end
end
