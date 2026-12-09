# frozen_string_literal: true

# The fields shared by New and Edit: title, amount, month, a Lexxy rich-text
# description and, when editing, a Completed checkbox. Each field shows its
# first error. The editor allows no attachments or tables.
class Views::Budgets::Requests::Form < Components::Base
  def initialize(budget:, request:, months:, amount_input: nil)
    @amount_input = amount_input
    @budget = budget
    @request = request
    @months = months
    super()
  end

  def view_template
    action = @request.persisted? ? budget_request_path(@budget, @request) : budget_requests_path(@budget)
    RailsForm(action:, method: @request.persisted? ? :patch : :post, class: "space-y-6") do
      FormField do
        FormFieldLabel(for: "title") { "Title" }
        Input(type: :text, id: "title", name: "budget_request[title]", required: true, maxlength: 200,
              autocomplete: "off", value: @request.title)
        FormFieldError { errors_for(:title) }
      end
      div(class: "grid gap-6 sm:grid-cols-2") do
        FormField do
          FormFieldLabel(for: "amount") { "Amount" }
          div(class: "relative") do
            span(class: "pointer-events-none absolute inset-y-0 left-3 flex items-center text-sm text-muted-foreground") { "$" }
            Input(type: :text, id: "amount", name: "budget_request[amount]", required: true, inputmode: "decimal",
                  autocomplete: "off", placeholder: "0.00", class: "pl-7", value: amount_value)
          end
          FormFieldError { errors_for(:amount, :amount_cents) }
        end
        FormField do
          FormFieldLabel(for: "month") { "Month" }
          div(class: "[&>div]:w-full") do
            NativeSelect(id: "month", name: "budget_request[month]", required: true) do
              month_options.each do |month|
                NativeSelectOption(value: month.strftime("%Y-%m"), selected: month == selected_month) { month.strftime("%B %Y") }
              end
            end
          end
          FormFieldError { errors_for(:month) }
        end
      end
      FormField do
        FormFieldLabel(for: "description") { "Description (optional)" }
        # class: Lexxy's content styles (lists, headings, quotes) are scoped to
        # .lexxy-content, which its own lexxy_rich_textarea_tag helper adds.
        tag(:"lexxy-editor", id: "description", name: "budget_request[description]", class: "lexxy-content",
            value: @request.description&.body&.to_html.to_s, attachments: "false", tables: "false",
            placeholder: "What is it for? Add links or details for the others.")
      end
      if @request.persisted?
        div(class: "flex items-center gap-2") do
          input(type: :hidden, name: "budget_request[completed]", value: "0")
          Checkbox(id: "completed", name: "budget_request[completed]", value: "1", checked: @request.completed?)
          FormFieldLabel(for: "completed") { "Completed" }
        end
      end
      div(class: "flex items-center gap-3") do
        Button(type: :submit, variant: :primary) { @request.persisted? ? "Save request" : "Add request" }
        Link(href: back_path, variant: :ghost) { "Cancel" }
      end
    end
  end

  private

  def back_path = budget_requests_path(@budget, month: (@request.month_in_database || @request.month)&.strftime("%Y-%m"))

  # After a failed save with a malformed month, fall back to this month
  # rather than letting the browser pick the first option.
  def selected_month = @request.month || Date.current.beginning_of_month

  def month_options
    (@months + [ @request.month_in_database ].compact).uniq.sort
  end

  def amount_value
    return @amount_input if @amount_input
    @request.amount && ActiveSupport::NumberHelper.number_to_rounded(@request.amount, precision: 2)
  end

  # One message per field: amount's own message first, else amount_cents' worded as "Amount".
  def errors_for(*attrs)
    message = attrs.lazy.flat_map { |attr| @request.errors.full_messages_for(attr) }.first
    message&.sub("Amount cents", "Amount")
  end
end
