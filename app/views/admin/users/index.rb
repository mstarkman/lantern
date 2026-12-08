# frozen_string_literal: true

# Admin page: everyone with an account or a pending invitation, and a form to
# invite someone new.
class Views::Admin::Users::Index < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def initialize(users:, invite: User.new)
    @users = users
    @invite = invite
    super()
  end

  def view_template
    content_for(:title, "Manage users · Lantern")

    render Components::Page.new(title: "Manage users", width: :table) do
      invite_card
      users_table
      just_you if @users.size == 1
    end
  end

  private

  def invite_card
    Card do
      CardHeader do
        CardTitle { "Invite someone" }
        CardDescription { "They'll get an email with a link to enter their name and choose a password." }
      end
      CardContent do
        RailsForm(action: admin_invitations_path, class: "space-y-6") do
          FormField do
            FormFieldLabel(for: "email_address") { "Email address" }
            Input(type: :email, id: "email_address", name: "email_address", required: true,
                  autocomplete: "off", value: @invite.email_address)
            FormFieldError { @invite.errors.full_messages_for(:email_address).to_sentence }
          end
          Button(type: :submit) { "Send invitation" }
        end
      end
    end
  end

  def users_table
    Table do
      TableHeader do
        TableRow do
          TableHead { "Name" }
          TableHead { "Email" }
          TableHead { "Role" }
          TableHead { "Status" }
          TableHead { span(class: "sr-only") { "Actions" } }
        end
      end
      TableBody do
        @users.each { |user| user_row(user) }
      end
    end
  end

  # The list always includes the signed-in admin, so it's never truly empty:
  # when they're the only one, the empty state invites someone.
  def just_you
    render Components::EmptyState.new(
      icon: :user_plus, title: "It's just you so far",
      description: "Invite someone with the form above. Once they accept, you can add them to budgets."
    )
  end

  def user_row(user)
    TableRow(data: { user_id: user.id }) do
      TableCell(class: "font-medium") { user.name_missing? ? "—" : user.full_name }
      TableCell { user.email_address }
      TableCell { Badge { "Admin" } if user.admin? }
      TableCell { status(user) }
      TableCell(class: "text-right") { actions(user) }
    end
  end

  def status(user)
    if user.invited?
      div(class: "flex items-center gap-2") do
        Badge(variant: :outline) { "Invited" }
        span(class: "text-xs text-muted-foreground") { user.invitation_sent_at.to_date.to_fs(:long) } if user.invitation_sent_at
      end
    else
      Badge(variant: :success) { "Active" }
    end
  end

  def actions(user)
    div(class: "flex justify-end gap-2") do
      if user.invited?
        RailsForm(action: admin_invitation_resend_path(user), class: "inline") do
          Button(type: :submit, variant: :outline, size: :sm) { "Resend" }
        end
      end
      Link(href: edit_admin_user_path(user), variant: :outline, size: :sm) { "Edit" }
      remove_dialog(user) unless user == Current.user
    end
  end

  # AlertDialogAction is a <button>, and a form can't go inside one, so the
  # confirm button is a submit button in its own DELETE form.
  def remove_dialog(user)
    AlertDialog do
      AlertDialogTrigger do
        Button(variant: :destructive, size: :sm) { "Remove" }
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Remove #{user.full_name}?" }
          AlertDialogDescription { "This deletes their account." }
        end
        AlertDialogFooter do
          AlertDialogCancel { "Cancel" }
          RailsForm(action: admin_user_path(user), method: :delete) do
            Button(variant: :destructive, type: :submit) { "Remove" }
          end
        end
      end
    end
  end
end
