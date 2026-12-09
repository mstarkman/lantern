# frozen_string_literal: true

# A budget's page, where a dashboard tile leads. For now it has one section,
# a Requests tile linking to the budget's requests with this month's count and total.
class Views::Budgets::Show < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def initialize(budget:, month:, count:, total_cents:)
    @budget = budget
    @month = month
    @count = count
    @total_cents = total_cents
    super()
  end

  def view_template
    content_for(:title, "#{@budget.name} · Lantern")

    render Components::Page.new(title: @budget.name, width: :table,
                                breadcrumbs: [ [ "Dashboard", dashboard_path ], [ @budget.name ] ]) do
      ul(class: "grid gap-4 sm:grid-cols-2") do
        li { requests_tile }
      end
    end
  end

  private

  def requests_tile
    a(href: budget_requests_path(@budget), data: { section: "requests" },
      class: "group block h-full rounded-xl focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring") do
      Card(class: "h-full space-y-4 border-brand-border p-6 transition-colors group-hover:border-brand-border-strong group-hover:bg-muted/50") do
        div(class: "flex items-center justify-between gap-3") do
          div(class: "flex items-center gap-3") do
            span(class: "flex size-9 shrink-0 items-center justify-center rounded-lg bg-brand-muted text-brand") do
              Lucide::Receipt(class: "size-5")
            end
            h2(class: "text-lg font-semibold") { "Requests" }
          end
          Lucide::ChevronRight(class: "size-5 text-muted-foreground")
        end
        p(class: "text-sm text-muted-foreground") { "What people want to spend money on, month by month." }
        div(class: "flex items-baseline justify-between border-t pt-4") do
          span(class: "text-sm text-muted-foreground") do
            "#{@count} #{"request".pluralize(@count)} in #{@month.strftime("%B %Y")}"
          end
          span(class: "font-semibold tabular-nums") { ActiveSupport::NumberHelper.number_to_currency(BigDecimal(@total_cents) / 100) }
        end
      end
    end
  end
end
