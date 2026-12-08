# frozen_string_literal: true

# The layout for signed-in pages. SignedInController uses it.
class Components::Layouts::App < Components::Layouts::Base
  private

  def page(&)
    app_header
    flash_messages
    main(&)
  end

  def app_header
    header(class: "mx-auto flex max-w-6xl items-center justify-between px-6 py-6") do
      a(href: dashboard_path, class: "text-xl font-semibold tracking-tight") { "Lantern" }
      nav(class: "flex items-center gap-2") do
        Link(href: edit_settings_path) { "Settings" }
        Link(href: admin_invitations_path) { "Invite people" } if Current.user.admin?
      end
      div(class: "flex items-center gap-3") do
        span(class: "text-sm text-muted-foreground") { Current.user.email_address }
        RailsForm(action: session_path, method: :delete) do
          Button(type: :submit, variant: :ghost) { "Sign out" }
        end
      end
    end
  end
end
