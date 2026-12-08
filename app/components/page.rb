# frozen_string_literal: true

# The content column of a signed-in page: a centered column with the page's
# heading, then whatever the block renders. Every signed-in page view starts
# with it.
#
#   render Components::Page.new(title: "Settings", width: :form) do
#     Card { ... }
#   end
#
# Widths:
#   :form  (max-w-2xl) a single form card (Settings, Edit user)
#   :table (max-w-4xl) pages with a table, with or without a form (Manage users)
#   :wide  (max-w-6xl) everything else (Dashboard)
#
# The column sits in SidebarInset, a flex column, where an mx-auto box with no
# width shrinks to its content: w-full keeps it at its full max width.
class Components::Page < Components::Base
  WIDTHS = {
    form: "max-w-2xl",
    table: "max-w-4xl",
    wide: "max-w-6xl"
  }.freeze

  def initialize(title:, width: :wide)
    @title = title
    @width = WIDTHS.fetch(width)
    super()
  end

  def view_template(&)
    div(class: "mx-auto w-full #{@width} space-y-8 px-6 py-10") do
      h1(class: "text-3xl font-bold tracking-tight") { @title }
      yield if block_given?
    end
  end
end
