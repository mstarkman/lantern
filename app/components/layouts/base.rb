# frozen_string_literal: true

# The HTML document shared by every layout: <head>, <body> and flash
# messages. Not used directly: a layout subclass such as Layouts::Public
# fills the body in with #page.
#
# Phlex::Rails::Layout lets Rails render a Phlex class as a layout: the
# block is the page body, and `yield(:name)` outputs `content_for(:name)`.
class Components::Layouts::Base < Components::Base
  include Phlex::Rails::Layout
  include Phlex::Rails::Helpers::ContentFor
  include Phlex::Rails::Helpers::Flash

  def view_template(&)
    doctype
    html(lang: "en") do
      head { head_tags { yield(:head) } }
      body(class: [ "bg-background text-foreground antialiased", theme ]) { page(&) }
    end
  end

  private

  # The color theme class on <body>: "light", "dark" or "system" (see
  # app/assets/tailwind/application.css). Public pages always follow the
  # device; Layouts::App uses the signed-in user's choice.
  def theme = "system"

  # The <body> contents. Subclasses render a <main> for the page (directly or
  # through a component such as SidebarInset) and any header or footer.
  def page(&)
    raise NotImplementedError, "#{self.class} must define #page"
  end

  def flash_messages
    return if flash.empty?

    div(class: "mx-auto w-full max-w-6xl space-y-2 px-6") do
      flash.each do |type, message|
        Alert(variant: (type.to_s == "alert" ? :destructive : nil), data: { flash: type }) do
          AlertDescription { message }
        end
      end
    end
  end

  def head_tags
    title { content_for?(:title) ? content_for(:title) : "Lantern" }
    meta(name: "viewport", content: "width=device-width,initial-scale=1")
    meta(name: "apple-mobile-web-app-capable", content: "yes")
    meta(name: "application-name", content: "Lantern")
    meta(name: "mobile-web-app-capable", content: "yes")
    csrf_meta_tags
    csp_meta_tag
    yield
    link(rel: "icon", href: Components::Logo.icon_path("icon.png"), type: "image/png")
    link(rel: "icon", href: Components::Logo.icon_path("icon.svg"), type: "image/svg+xml")
    link(rel: "apple-touch-icon", href: Components::Logo.icon_path("icon.png"))
    stylesheet_link_tag("lexxy", "data-turbo-track": "reload")
    stylesheet_link_tag(:app, "data-turbo-track": "reload")
    javascript_importmap_tags
  end
end
