# frozen_string_literal: true

# Lantern's mark: an amber flame on a rounded tile. In light mode the tile
# is near-black (#171717); in dark mode (Tailwind's `dark:` variant: the
# `.dark` theme, or `.system` on a device in dark mode) it turns white
# (#fafafa) and the flame deepens so it still reads on white. The flame
# colors are exact hex values, not Tailwind's amber scale (whose v4 oklch
# values differ slightly), so they match public/icon.svg, the same drawing
# for the favicon, which switches with the browser's color scheme instead.
#
#   render Components::Logo.new                    # the mark alone, 28px
#   render Components::Logo.new(wordmark: true)    # the mark followed by "Lantern"
#   render Components::Logo.new(size: "size-10")   # a different size
class Components::Logo < Components::Base
  FLAME = "M16 6.5C20.6 11.6 23 15.2 23 18.8a7 7 0 0 1-14 0C9 15.2 11.4 11.6 16 6.5Z"
  CORE = "M16 15c1.9 2.1 2.8 3.6 2.8 5a2.8 2.8 0 0 1-5.6 0c0-1.4.9-2.9 2.8-5Z"
  # Bump this whenever public/icon.svg or public/icon.png changes. Every icon
  # link carries it as ?v=, so browsers fetch the new file instead of a cached
  # one (production caches public/ for a year). The static error pages in
  # public/*.html hard-code it; test/config/icons_test.rb checks they match.
  ICON_VERSION = "2"

  # "/icon.svg?v=2": the URL to link an icon in public/ with. Only for the
  # files in public/ (icon.svg, icon.png), not for pipeline assets.
  def self.icon_path(file) = "/#{file}?v=#{ICON_VERSION}"

  # Light mode / dark mode fills. public/icon.svg uses the same values.
  FLAME_FILL = "fill-[#f59e0b] dark:fill-[#d97706]"
  CORE_FILL = "fill-[#fde68a] dark:fill-[#fcd34d]"

  def initialize(wordmark: false, size: "size-7")
    @wordmark = wordmark
    @size = size
  end

  def view_template
    if @wordmark
      span(class: "flex items-center gap-2") do
        mark
        span(class: "text-xl font-semibold tracking-tight") { "Lantern" }
      end
    else
      mark
    end
  end

  private

  def mark
    svg(
      viewBox: "0 0 32 32",
      class: "#{@size} shrink-0",
      aria_hidden: (@wordmark ? "true" : nil),
      role: (@wordmark ? nil : "img"),
      aria_label: (@wordmark ? nil : "Lantern")
    ) do |s|
      s.rect(width: "32", height: "32", rx: "7.5", class: "fill-primary")
      s.path(d: FLAME, class: FLAME_FILL)
      s.path(d: CORE, class: CORE_FILL)
    end
  end
end
