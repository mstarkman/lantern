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
      members_card
      add_card
    end
  end

  private

  def admin_count
    @admin_count ||= memberships.count(&:admin?)
  end

  # Same rule as BudgetMembership#last_admin?, from the loaded memberships
  # instead of a query per row.
  def last_admin?(membership)
    membership.admin? && admin_count == 1
  end

  def memberships
    # Ordered like Manage users: by last name, then first name, nameless last.
    @memberships ||= @budget.memberships.includes(:user).joins(:user).merge(User.for_admin_list).to_a
  end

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

  def members_card
    Card do
      CardHeader do
        CardTitle { "Members" }
        CardDescription { "Admins of this budget can manage it. Its last admin can't be made a member or removed." }
      end
      CardContent(class: "space-y-4") do
        # A budget loses its members when their accounts are removed.
        if memberships.empty?
          no_members
        else
          if admin_count.zero?
            Alert(variant: :warning, role: "alert") do
              AlertDescription { "This budget has no admin. Make someone an admin." }
            end
          end
          members_table
        end
      end
    end
  end

  def no_members
    render Components::EmptyState.new(
      icon: :users, title: "No one is in this budget", bordered: false,
      description: 'Add someone below and tick "Budget admin" so the budget has someone to manage it.'
    )
  end

  def members_table
    Table do
      TableHeader do
        TableRow do
          TableHead { "Name" }
          TableHead(class: "hidden md:table-cell") { "Email" }
          TableHead { "Role" }
          TableHead { span(class: "sr-only") { "Actions" } }
        end
      end
      TableBody do
        memberships.each { |membership| member_row(membership) }
      end
    end
  end

  def member_row(membership)
    user = membership.user
    TableRow(data: { membership_id: membership.id }) do
      TableCell do
        span(class: "font-medium") { user.full_name }
        # On narrow screens the Email column is hidden, so show it here.
        unless user.name_missing?
          span(class: "block text-xs text-muted-foreground md:hidden") { user.email_address }
        end
      end
      TableCell(class: "hidden md:table-cell") { user.email_address }
      TableCell do
        if membership.admin?
          Badge(variant: :brand) { "Admin" }
        else
          span(class: "text-muted-foreground") { "Member" }
        end
      end
      TableCell(class: "text-right") { member_actions(membership) }
    end
  end

  # The last admin can't be demoted or removed (BudgetMembership), so those
  # buttons aren't shown for them.
  def member_actions(membership)
    div(class: "flex flex-col items-end gap-2 sm:flex-row sm:justify-end") do
      if membership.normal?
        access_level_button(membership, "admin", "Make admin")
      elsif !last_admin?(membership)
        access_level_button(membership, "normal", "Make member")
      end
      remove_dialog(membership) unless last_admin?(membership)
    end
  end

  def access_level_button(membership, access_level, label)
    RailsForm(action: admin_budget_membership_path(@budget, membership), method: :patch, class: "inline") do
      input(type: :hidden, name: "access_level", value: access_level)
      Button(type: :submit, variant: :outline, size: :sm) { label }
    end
  end

  # AlertDialogAction is a <button>, and a form can't go inside one, so the
  # confirm button is a submit button in its own DELETE form.
  def remove_dialog(membership)
    name = membership.user.full_name
    AlertDialog do
      AlertDialogTrigger do
        Button(variant: :destructive, size: :sm) { "Remove" }
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Remove #{name} from #{@budget.name_in_database}?" }
          AlertDialogDescription { "They'll lose access to this budget. Their account and the requests they made stay." }
        end
        AlertDialogFooter do
          AlertDialogCancel { "Cancel" }
          RailsForm(action: admin_budget_membership_path(@budget, membership), method: :delete) do
            Button(variant: :destructive, type: :submit) { "Remove" }
          end
        end
      end
    end
  end

  def add_card
    candidates = User.for_admin_list.where.not(id: memberships.map(&:user_id))

    Card do
      CardHeader { CardTitle { "Add a person" } }
      CardContent do
        if candidates.empty?
          p(class: "text-sm text-muted-foreground") { "Everyone is already a member of this budget." }
        else
          add_form(candidates)
        end
      end
    end
  end

  def add_form(candidates)
    RailsForm(action: admin_budget_memberships_path(@budget), class: "space-y-6") do
      FormField do
        FormFieldLabel(for: "user_id") { "Person" }
        NativeSelect(id: "user_id", name: "user_id", required: true) do
          candidates.each { |user| NativeSelectOption(value: user.id) { user.full_name } }
        end
        FormFieldError()
      end
      div(class: "flex items-center gap-2") do
        input(type: :hidden, name: "admin", value: "0")
        Checkbox(id: "admin", name: "admin", value: "1")
        FormFieldLabel(for: "admin") { "Budget admin" }
      end
      Button(type: :submit) { "Add to budget" }
    end
  end
end
