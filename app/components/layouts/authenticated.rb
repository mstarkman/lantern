# frozen_string_literal: true

# The layout for pages that need a signed-in user (AuthenticatedController
# and its subclasses). Its header shows who is signed in, links to
# settings (and the admin page, for admins) and a sign-out button.
class Components::Layouts::Authenticated < Components::Layouts::Base
  private

  def page(&)
    app_header
    flash_messages
    main(class: "mx-auto max-w-6xl px-6 py-10", &)
  end

  def app_header
    header(class: "border-b") do
      div(class: "mx-auto flex max-w-6xl items-center justify-between px-6 py-4") do
        a(href: home_path, class: "text-xl font-semibold tracking-tight") { "Lantern" }
        div(class: "flex items-center gap-4") do
          span(class: "text-sm text-muted-foreground", data: { signed_in_as: true }) { current_user.email }
          Link(href: admin_path, variant: :ghost, size: :sm) { "Admin" } if current_user.admin?
          Link(href: settings_path, variant: :ghost, size: :sm) { "Settings" }
          render Components::SignOutButton.new
        end
      end
    end
  end
end
