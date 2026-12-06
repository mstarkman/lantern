# frozen_string_literal: true

# The HTML document shared by both layouts: <head>, <body> and flash
# messages. Not used directly: controllers pick Layouts::Public or
# Layouts::Authenticated, which fill the body in with #page.
#
# Phlex::Rails::Layout lets Rails render a Phlex class as a layout: the
# block is the page body, and `yield(:name)` outputs `content_for(:name)`.
class Components::Layouts::Base < Components::Base
  include Phlex::Rails::Layout
  include Phlex::Rails::Helpers::ContentFor
  include Phlex::Rails::Helpers::Flash

  register_value_helper :current_user
  register_value_helper :signed_in?

  def view_template(&)
    doctype
    html(lang: "en") do
      head { head_tags { yield(:head) } }
      body(class: "bg-background text-foreground antialiased") { page(&) }
    end
  end

  private

  # The <body> contents. Subclasses render their header, `main { yield }`
  # and any footer here.
  def page(&)
    raise NotImplementedError, "#{self.class} must define #page"
  end

  def flash_messages
    return if flash.empty?

    div(class: "mx-auto max-w-6xl space-y-2 px-6") do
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
    link(rel: "icon", href: "/icon.png", type: "image/png")
    link(rel: "icon", href: "/icon.svg", type: "image/svg+xml")
    link(rel: "apple-touch-icon", href: "/icon.png")
    stylesheet_link_tag(:app, "data-turbo-track": "reload")
    javascript_importmap_tags
  end
end
