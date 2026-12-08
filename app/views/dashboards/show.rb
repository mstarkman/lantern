# frozen_string_literal: true

# The signed-in dashboard: one tile per budget the user belongs to, each
# linking to the budget's page, with an "Admin" badge where the user is an
# admin of that budget. A user with no budgets sees an empty state.
class Views::Dashboards::Show < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  # budgets: the user's budgets, in the order to show them.
  # admin_budget_ids: ids of the budgets the user is an admin of.
  def initialize(budgets:, admin_budget_ids:)
    @budgets = budgets.to_a # one query, then any? and each use the loaded rows
    @admin_budget_ids = admin_budget_ids.to_set
    super()
  end

  def view_template
    content_for(:title, "Dashboard · Lantern")

    render Components::Page.new(title: "Dashboard") do
      if @budgets.any?
        budget_tiles
      else
        no_budgets
      end
    end
  end

  private

  def budget_tiles
    section(aria_label: "Your budgets") do
      ul(class: "grid gap-4 sm:grid-cols-2 lg:grid-cols-3") do
        @budgets.each { |budget| li { budget_tile(budget) } }
      end
    end
  end

  def budget_tile(budget)
    a(
      href: budget_path(budget),
      data: { budget_tile: budget.id },
      class: "group block h-full rounded-xl focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
    ) do
      Card(class: "flex h-full items-center justify-between gap-3 border-brand-border p-6 transition-colors group-hover:border-brand-border-strong group-hover:bg-muted/50") do
        div(class: "flex min-w-0 items-center gap-3") do
          span(class: "flex size-9 shrink-0 items-center justify-center rounded-lg bg-brand-muted text-brand") do
            Lucide::Wallet(class: "size-5")
          end
          h2(class: "truncate text-lg font-semibold") { budget.name }
        end
        Badge(variant: :brand, size: :sm, class: "shrink-0") { "Admin" } if @admin_budget_ids.include?(budget.id)
      end
    end
  end

  def no_budgets
    Card(class: "max-w-xl") do
      CardHeader do
        CardTitle { "No budgets yet" }
        CardDescription do
          "When someone adds you to a budget, it will show up here."
        end
      end
    end
  end
end
