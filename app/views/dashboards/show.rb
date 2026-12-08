# frozen_string_literal: true

# The signed-in dashboard: one tile per budget the user belongs to, each
# linking to the budget's page, with an "Admin" badge where the user is an
# admin of that budget. A user with no budgets sees an empty state (with a
# Create a budget button for app admins).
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

  # App admins can create budgets, so they get a way to start one. Everyone
  # else waits to be added.
  def no_budgets
    if Current.user.admin?
      render Components::EmptyState.new(
        icon: :wallet, title: "No budgets yet",
        description: "Create a budget and add the people you share it with. It will show up here as a tile."
      ) do
        Link(href: admin_budgets_path, variant: :primary, class: "gap-1.5") do
          Lucide::Plus(class: "size-4")
          span { "Create a budget" }
        end
      end
    else
      render Components::EmptyState.new(
        icon: :wallet, title: "No budgets yet",
        description: "When someone adds you to a budget, it will show up here as a tile you can open."
      )
    end
  end
end
