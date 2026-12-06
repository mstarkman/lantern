# frozen_string_literal: true

# The application layout, as a Phlex component. ApplicationController uses
# it for every page (`layout -> { Components::Layout }`). Phlex::Rails::Layout
# lets Rails render it as a layout: `yield` is the page body, and
# `yield(:name)` outputs `content_for(:name)` from the page.
class Components::Layout < Components::Base
  include Phlex::Rails::Layout
  include Phlex::Rails::Helpers::ContentFor

  def view_template
    doctype
    html(lang: "en") do
      head { head_tags { yield(:head) } }
      body(class: "bg-background text-foreground antialiased") do
        site_header
        main { yield }
        site_footer
      end
    end
  end

  private

  def head_tags
    title { content_for?(:title) ? content_for(:title) : "Lantern" }
    meta(name: "viewport", content: "width=device-width,initial-scale=1")
    meta(name: "apple-mobile-web-app-capable", content: "yes")
    meta(name: "application-name", content: "Lantern")
    meta(name: "mobile-web-app-capable", content: "yes")
    csrf_meta_tags
    csp_meta_tag
    yield
    link(rel: "icon", href: "/icon.png", type: "image/png")
    link(rel: "icon", href: "/icon.svg", type: "image/svg+xml")
    link(rel: "apple-touch-icon", href: "/icon.png")
    stylesheet_link_tag(:app, "data-turbo-track": "reload")
    javascript_importmap_tags
  end

  def site_header
    header(class: "mx-auto flex max-w-6xl items-center justify-between px-6 py-6") do
      a(href: root_path, class: "flex items-center gap-2") do
        span(class: "text-xl font-semibold tracking-tight") { "Lantern" }
        Badge(variant: :amber, size: :sm) { "Early preview" }
      end
      Link(href: root_path(anchor: "how-it-works"), variant: :ghost) { "How it works" }
    end
  end

  def site_footer
    footer(class: "mx-auto max-w-6xl px-6 py-10 text-sm text-muted-foreground") do
      "Lantern is a personal project and still being built."
    end
  end
end
