# frozen_string_literal: true

# Admin page: invite someone by email and see everyone's invitation status.
class Views::Admin::Invitations::Index < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def initialize(users:, invite: User.new)
    @users = users
    @invite = invite
    super()
  end

  def view_template
    content_for(:title, "Invite people · Lantern")

    div(class: "mx-auto max-w-6xl space-y-8 px-6 py-10") do
      h1(class: "text-3xl font-bold tracking-tight") { "Invite people" }
      invite_card
      users_table
    end
  end

  private

  def invite_card
    Card(class: "max-w-xl") do
      CardHeader do
        CardTitle { "Send an invitation" }
        CardDescription { "They'll get an email with a link to choose a password." }
      end
      CardContent do
        RailsForm(action: admin_invitations_path, class: "space-y-6") do
          FormField do
            FormFieldLabel(for: "email_address") { "Email address" }
            Input(type: :email, id: "email_address", name: "email_address", required: true,
                  autofocus: true, autocomplete: "off", value: @invite.email_address)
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
          TableHead { "Email" }
          TableHead { "Status" }
          TableHead { "Invited" }
          TableHead { "" }
        end
      end
      TableBody do
        @users.each { |user| user_row(user) }
      end
    end
  end

  def user_row(user)
    TableRow do
      TableCell { user.email_address }
      TableCell { status_badge(user) }
      TableCell { user.invitation_sent_at&.to_fs(:long) }
      TableCell do
        if user.invited?
          RailsForm(action: resend_admin_invitation_path(user)) do
            Button(type: :submit, variant: :outline, size: :sm) { "Resend" }
          end
        end
      end
    end
  end

  def status_badge(user)
    if user.admin?
      Badge { "Admin" }
    elsif user.invited?
      Badge(variant: :outline) { "Invited" }
    else
      Badge(variant: :success) { "Active" }
    end
  end
end
