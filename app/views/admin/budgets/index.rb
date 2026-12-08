# frozen_string_literal: true

# Admin page: every budget, with its member count, and a form to create one.
# Budgets left with no admin (after a user was removed) get a "No admin" badge.
class Views::Admin::Budgets::Index < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  # budgets: Budget rows selected with members_count and admins_count
  # (Admin::BudgetsController#budgets_with_counts).
  def initialize(budgets:, budget:, users:, user_id:)
    @budgets = budgets
    @budget = budget
    @users = users
    @user_id = user_id.to_s
    super()
  end

  def view_template
    content_for(:title, "Manage budgets · Lantern")

    render Components::Page.new(title: "Manage budgets", width: :table) do
      new_budget_card
      # The grouped relation's size is a Hash, so check empty? instead.
      if @budgets.empty?
        render Components::EmptyState.new(
          icon: :wallet, title: "No budgets yet",
          description: "Use the form above to create the first one. Budgets you create are listed here with their member counts."
        )
      else
        budgets_table
      end
    end
  end

  private

  def new_budget_card
    Card do
      CardHeader do
        CardTitle { "New budget" }
        CardDescription { "The first member becomes the budget's admin. You can add more people next." }
      end
      CardContent do
        RailsForm(action: admin_budgets_path, class: "space-y-6") do
          FormField do
            FormFieldLabel(for: "name") { "Name" }
            Input(type: :text, id: "name", name: "name", required: true, maxlength: 100,
                  autocomplete: "off", value: @budget.name)
            FormFieldError { @budget.errors.full_messages_for(:name).to_sentence }
          end
          FormField do
            FormFieldLabel(for: "user_id") { "First member" }
            NativeSelect(id: "user_id", name: "user_id", required: true) do
              @users.each do |user|
                NativeSelectOption(value: user.id, selected: user.id.to_s == @user_id) { user.full_name }
              end
            end
            FormFieldError { @budget.errors.full_messages_for(:base).to_sentence }
          end
          Button(type: :submit) { "Create budget" }
        end
      end
    end
  end

  def budgets_table
    Table do
      TableHeader do
        TableRow do
          TableHead { "Name" }
          TableHead { "Members" }
          TableHead { span(class: "sr-only") { "Actions" } }
        end
      end
      TableBody do
        @budgets.each { |budget| budget_row(budget) }
      end
    end
  end

  def budget_row(budget)
    TableRow(data: { budget_id: budget.id }) do
      TableCell(class: "font-medium") do
        div(class: "flex items-center gap-2") do
          span { budget.name }
          Badge(variant: :destructive) { "No admin" } if budget.admins_count.zero?
        end
      end
      TableCell { budget.members_count.to_s }
      TableCell(class: "text-right") do
        Link(href: edit_admin_budget_path(budget), variant: :outline, size: :sm) { "Edit" }
      end
    end
  end
end
