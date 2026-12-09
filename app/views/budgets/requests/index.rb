# frozen_string_literal: true

# A budget's requests for one month: a month picker (arrows and a menu of the
# eight-month window), a requester filter, the month's requests with their
# total, and an empty state. The description shows only as a plain-text
# preview, never as HTML.
class Views::Budgets::Requests::Index < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def initialize(budget:, month:, requests:, months:, members:, requester:)
    @members = members
    @requester = requester
    @budget = budget
    @month = month
    @requests = requests.to_a
    @months = months
    super()
  end

  def view_template
    content_for(:title, "Requests · #{@budget.name} · Lantern")

    render Components::Page.new(title: "Requests", width: :table,
                                breadcrumbs: [ [ "Dashboard", dashboard_path ], [ @budget.name, budget_path(@budget) ], [ "Requests" ] ]) do
      toolbar
      if @requests.any?
        requests_card
      else
        no_requests
      end
    end
  end

  private

  def month_param(month) = month.strftime("%Y-%m")
  def month_name(month) = month.strftime("%B %Y")

  # Links keep the other filter: changing the month keeps the requester, and the reverse.
  def list_path(month: @month, requester: @requester)
    budget_requests_path(@budget, month: month_param(month), requested_by: requester&.id)
  end

  def toolbar
    div(class: "flex flex-wrap items-center justify-between gap-4") do
      div(class: "flex flex-wrap items-center gap-3") do
        nav(aria_label: "Month", class: "flex items-center gap-1") do
          month_arrow(@months.index(@month) - 1, "Previous month", Lucide::ChevronLeft)
          month_menu
          month_arrow(@months.index(@month) + 1, "Next month", Lucide::ChevronRight)
        end
        requester_menu
      end
      add_request_link
    end
  end

  def add_request_link
    Link(href: new_budget_request_path(@budget, month: month_param(@month)), variant: :primary, class: "gap-1.5") do
      Lucide::Plus(class: "size-4")
      span { "Add request" }
    end
  end

  # Jump straight to any month in the window, newest first.
  def month_menu
    current = Date.current.beginning_of_month
    DropdownMenu(options: { placement: "bottom-start" }) do
      DropdownMenuTrigger do
        Button(variant: :outline, class: "gap-1.5 font-semibold", aria_label: "Choose a month",
               data: { current_month: month_param(@month) }) do
          Lucide::Calendar(class: "size-4 text-muted-foreground")
          span { month_name(@month) }
          Lucide::ChevronDown(class: "size-4 text-muted-foreground")
        end
      end
      DropdownMenuContent(class: "w-64") do
        @months.reverse_each do |month|
          DropdownMenuItem(href: list_path(month:), class: "justify-between gap-2",
                           aria_current: (month == @month ? "true" : nil)) do
            span(class: (month == @month ? "font-semibold" : nil)) { month_name(month) }
            if month == current
              Badge(variant: :brand, size: :sm, class: "whitespace-nowrap") { "This month" }
            elsif month == @month
              Lucide::Check(class: "size-4")
            end
          end
        end
      end
    end
  end

  def requester_menu
    DropdownMenu(options: { placement: "bottom-start" }) do
      DropdownMenuTrigger do
        Button(variant: :outline, class: "gap-1.5", aria_label: "Filter by who requested") do
          Lucide::UserRound(class: "size-4 text-muted-foreground")
          span(class: "text-muted-foreground") { "Requested by:" }
          span { @requester ? @requester.full_name : "Everyone" }
          Lucide::ChevronDown(class: "size-4 text-muted-foreground")
        end
      end
      DropdownMenuContent(class: "w-56") do
        requester_item(nil, "Everyone")
        DropdownMenuSeparator()
        @members.each { |member| requester_item(member, member.full_name) }
      end
    end
  end

  def requester_item(member, label)
    selected = member == @requester
    DropdownMenuItem(href: list_path(requester: member), class: "justify-between gap-2") do
      span(class: (selected ? "font-semibold" : nil)) { label }
      Lucide::Check(class: "size-4") if selected
    end
  end

  def month_arrow(index, label, icon)
    if index.between?(0, @months.size - 1)
      Link(href: list_path(month: @months[index]), variant: :ghost, icon: true,
           aria_label: "#{label}: #{month_name(@months[index])}") do
        render icon.new(class: "size-4")
      end
    else
      Button(variant: :ghost, icon: true, disabled: true, aria_label: label) { render icon.new(class: "size-4") }
    end
  end

  def requests_card
    Card do
      ul(class: "divide-y") do
        @requests.each { |request| request_row(request) }
      end
      div(class: "flex items-center justify-between border-t bg-muted/40 px-6 py-4 rounded-b-xl") do
        span(class: "text-sm font-medium text-muted-foreground") do
          @requester ? "#{@requester.first_name}'s total for #{month_name(@month)}" : "Total for #{month_name(@month)}"
        end
        span(class: "text-lg font-semibold tabular-nums", data: { month_total: true }) do
          money(BigDecimal(@requests.sum(&:amount_cents)) / 100)
        end
      end
    end
  end

  def request_row(request)
    li(class: "flex items-start gap-3 px-6 py-4", data: { request_id: request.id }) do
      completion_toggle(request)
      div(class: "min-w-0 flex-1 space-y-1") do
        div(class: "flex flex-wrap items-center gap-2") do
          span(class: [ "font-medium", ("text-muted-foreground line-through" if request.completed?) ]) { request.title }
          Badge(variant: :success, size: :sm) { "Completed" } if request.completed?
        end
        preview = request.description.to_plain_text.squish
        p(class: "truncate text-sm text-muted-foreground") { preview } if preview.present?
        p(class: "text-xs text-muted-foreground") { "Requested by #{request.requested_by&.first_name || "a former member"}" }
      end
      div(class: "flex shrink-0 items-center gap-3") do
        span(class: "font-semibold tabular-nums") { money(request.amount) }
        Link(href: edit_budget_request_path(@budget, request), variant: :outline, size: :sm,
             aria_label: "Edit #{request.title}") { "Edit" }
      end
    end
  end

  # A round button that marks the request complete (POST) or not complete
  # (DELETE) and comes back to this month and filter. Works without JavaScript.
  def completion_toggle(request)
    path = budget_request_completion_path(@budget, request, requested_by: @requester&.id)
    RailsForm(action: path, method: request.completed? ? :delete : :post, class: "-ml-2 shrink-0") do
      if request.completed?
        Button(type: :submit, variant: :ghost, size: :icon, aria_label: "Mark #{request.title} not complete",
               title: "Mark not complete", aria_pressed: "true", class: "text-success") { Lucide::CircleCheck(class: "size-5") }
      else
        Button(type: :submit, variant: :ghost, size: :icon, aria_label: "Mark #{request.title} complete",
               title: "Mark complete", aria_pressed: "false", class: "text-muted-foreground") { Lucide::Circle(class: "size-5") }
      end
    end
  end

  def no_requests_from_requester
    render Components::EmptyState.new(
      icon: :receipt, title: "No requests from #{@requester.full_name} in #{month_name(@month)}",
      description: "Try another month, or see everyone's requests for #{month_name(@month)}."
    ) do
      Link(href: list_path(requester: nil), variant: :outline) { "Show everyone" }
    end
  end

  def money(amount) = ActiveSupport::NumberHelper.number_to_currency(amount)

  def no_requests
    return no_requests_from_requester if @requester

    render Components::EmptyState.new(
      icon: :receipt, title: "No requests for #{month_name(@month)}",
      description: "Add something you want to spend money on this month, and everyone in #{@budget.name} will see it here."
    ) do
      add_request_link
    end
  end
end
