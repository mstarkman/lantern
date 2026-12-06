# frozen_string_literal: true

# The layout for pages anyone can see, such as the landing page. Its header
# offers "Sign in", or a way back into the app for a signed-in user.
# ApplicationController uses it by default.
class Components::Layouts::Public < Components::Layouts::Base
  private

  def page(&)
    site_header
    flash_messages
    main(&)
    site_footer
  end

  def site_header
    header(class: "mx-auto flex max-w-6xl items-center justify-between px-6 py-6") do
      a(href: root_path, class: "flex items-center gap-2") do
        span(class: "text-xl font-semibold tracking-tight") { "Lantern" }
        Badge(variant: :amber, size: :sm) { "Early preview" }
      end
      nav(class: "flex items-center gap-2") do
        Link(href: root_path(anchor: "how-it-works"), variant: :ghost) { "How it works" }
        if signed_in?
          Link(href: home_path, variant: :primary) { "Open Lantern" }
        else
          # Sign-in leaves the site for WorkOS, so skip Turbo's fetch.
          Link(href: sign_in_path, variant: :primary, data: { turbo: "false" }) { "Sign in" }
        end
      end
    end
  end

  def site_footer
    footer(class: "mx-auto max-w-6xl px-6 py-10 text-sm text-muted-foreground") do
      "Lantern is a personal project and still being built."
    end
  end
end
