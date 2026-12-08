# frozen_string_literal: true

# The layout for pages anyone can see, such as the landing page.
# ApplicationController uses it by default.
class Components::Layouts::Public < Components::Layouts::Base
  extend Phlex::Rails::HelperMacros
  register_value_helper :authenticated?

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
        if authenticated?
          Link(href: dashboard_path, variant: :primary) { "Open Lantern" }
        else
          Link(href: new_session_path, variant: :primary) { "Sign in" }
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
