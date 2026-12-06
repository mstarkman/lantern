# frozen_string_literal: true

# The public landing page at "/". The budget it shows is made-up example
# data (EXAMPLE_*), not anything stored in the database.
class Views::Landing::Index < Views::Base
  Category = Data.define(:name, :spent, :budget) do
    def percent = (spent * 100.0 / budget).round
    def remaining = budget - spent
    def over? = spent > budget
    def close? = spent < budget && percent >= 90
  end

  EXAMPLE_MONTH = "December 2026"
  EXAMPLE_INCOME = 5_200
  EXAMPLE_CATEGORIES = [
    Category.new(name: "Rent", spent: 1_800, budget: 1_800),
    Category.new(name: "Groceries", spent: 412, budget: 600),
    Category.new(name: "Dining out", spent: 276, budget: 300),
    Category.new(name: "Transport", spent: 148, budget: 200),
    Category.new(name: "Fun money", spent: 190, budget: 150)
  ].freeze
  EXAMPLE_SAVINGS = 1_000

  STEPS = [
    [ "1", "Track", "Record what you spend and sort it into categories that match how you actually live." ],
    [ "2", "Plan", "Give every dollar of next month's income a job before the month starts." ],
    [ "3", "Adjust", "See which categories are running hot and move money before you overspend." ]
  ].freeze

  def view_template
    header_bar
    hero
    Separator(class: "mx-auto max-w-6xl")
    how_it_works
    footer_bar
  end

  private

  def header_bar
    header(class: "mx-auto flex max-w-6xl items-center justify-between px-6 py-6") do
      div(class: "flex items-center gap-2") do
        span(class: "text-xl font-semibold tracking-tight") { "Lantern" }
        Badge(variant: :amber, size: :sm) { "Early preview" }
      end
      Link(href: "#how-it-works", variant: :ghost) { "How it works" }
    end
  end

  def hero
    section(class: "mx-auto grid max-w-6xl items-center gap-12 px-6 py-16 lg:grid-cols-2") do
      div(class: "space-y-6") do
        h1(class: "text-4xl font-bold tracking-tight sm:text-5xl") do
          plain "See where your money goes. "
          span(class: "text-muted-foreground") { "Decide where it goes next." }
        end
        p(class: "max-w-prose text-lg text-muted-foreground") do
          "Lantern is a personal budgeting tool that tracks your spending against a plan, " \
            "so you can spot trouble early instead of at the end of the month."
        end
        div(class: "flex flex-wrap gap-3") do
          Link(href: "#example-budget", variant: :primary, size: :lg) { "See an example month" }
          Link(href: "#how-it-works", variant: :outline, size: :lg) { "How it works" }
        end
      end
      example_budget
    end
  end

  def example_budget
    Card(id: "example-budget", class: "w-full scroll-mt-6 shadow-lg") do
      CardHeader do
        div(class: "flex items-center justify-between gap-2") do
          CardTitle { EXAMPLE_MONTH }
          Badge(variant: :outline, size: :sm) { "Example data" }
        end
        CardDescription { "#{money(total_spent)} spent of #{money(total_budget)} budgeted" }
      end
      CardContent do
        Tabs(default: "spending") do
          TabsList(class: "mb-4 grid w-full grid-cols-2") do
            TabsTrigger(value: "spending") { "Spending" }
            TabsTrigger(value: "plan") { "Plan" }
          end
          TabsContent(value: "spending") { spending_tab }
          TabsContent(value: "plan") { plan_tab }
        end
      end
    end
  end

  def spending_tab
    div(class: "space-y-4") do
      EXAMPLE_CATEGORIES.each { |category| category_row(category) }
      warnings
    end
  end

  def category_row(category)
    div(class: "space-y-1.5", data: { category: category.name }) do
      div(class: "flex items-center justify-between text-sm") do
        div(class: "flex items-center gap-2") do
          span(class: "font-medium") { category.name }
          status_badge(category)
        end
        span(class: "tabular-nums text-muted-foreground") do
          "#{money(category.spent)} / #{money(category.budget)}"
        end
      end
      Progress(
        value: category.percent,
        aria_label: "#{category.name}: #{category.percent}% of budget",
        class: progress_color(category)
      )
    end
  end

  def status_badge(category)
    if category.over?
      Badge(variant: :destructive, size: :sm) { "#{money(-category.remaining)} over" }
    elsif category.close?
      Badge(variant: :warning, size: :sm) { "#{category.percent}%" }
    end
  end

  def progress_color(category)
    if category.over? then "bg-destructive/20 [&>*]:bg-destructive"
    elsif category.close? then "bg-warning/20 [&>*]:bg-warning"
    end
  end

  def warnings
    flagged = EXAMPLE_CATEGORIES.select { |c| c.over? || c.close? }
    return if flagged.empty?

    Alert(variant: :warning, class: "mt-2") do
      AlertTitle { "Heads up" }
      AlertDescription do
        flagged.map { |c| c.over? ? "#{c.name} is over budget" : "#{c.name} is at #{c.percent}%" }.join(", ") +
          ". Move money from #{roomiest_categories.join(" or ")} to cover it."
      end
    end
  end

  def plan_tab
    div(class: "space-y-3 text-sm") do
      plan_row("Income", EXAMPLE_INCOME, emphasis: true)
      Separator()
      EXAMPLE_CATEGORIES.each { |c| plan_row(c.name, -c.budget) }
      plan_row("Savings", -EXAMPLE_SAVINGS)
      Separator()
      plan_row("Left to assign", EXAMPLE_INCOME - total_budget - EXAMPLE_SAVINGS, emphasis: true)
    end
  end

  def plan_row(label, amount, emphasis: false)
    div(class: [ "flex justify-between", ("font-semibold" if emphasis) ]) do
      span { label }
      span(class: "tabular-nums") { money(amount) }
    end
  end

  def how_it_works
    section(id: "how-it-works", class: "mx-auto max-w-6xl scroll-mt-6 px-6 py-16") do
      h2(class: "mb-8 text-2xl font-semibold tracking-tight") { "How it works" }
      div(class: "grid gap-6 md:grid-cols-3") do
        STEPS.each do |number, title, body|
          Card do
            CardHeader do
              Badge(variant: :primary, size: :sm, class: "w-fit") { "Step #{number}" }
              CardTitle(class: "pt-2") { title }
              CardDescription { body }
            end
          end
        end
      end
    end
  end

  def footer_bar
    footer(class: "mx-auto max-w-6xl px-6 py-10 text-sm text-muted-foreground") do
      "Lantern is a personal project and still being built."
    end
  end

  # The two categories with the most budget left, as places to move money from.
  def roomiest_categories
    EXAMPLE_CATEGORIES.reject { |c| c.over? || c.close? }.max_by(2, &:remaining).map(&:name)
  end

  def total_spent = EXAMPLE_CATEGORIES.sum(&:spent)
  def total_budget = EXAMPLE_CATEGORIES.sum(&:budget)

  def money(dollars) = ActiveSupport::NumberHelper.number_to_currency(dollars, precision: 0)
end
