# frozen_string_literal: true

# The layout for signed-in pages. SignedInController uses it. A full-height
# sidebar (Components::AppSidebar) sits beside the page; on small screens it
# slides out from a trigger in a thin top bar, beside the logo.
class Components::Layouts::App < Components::Layouts::Base
  private

  def theme = Current.user.theme

  def page(&)
    SidebarWrapper do
      render Components::AppSidebar.new(user: Current.user, current_path: view_context.request.path)
      SidebarInset do
        div(class: "flex h-12 items-center gap-2 border-b px-4 md:hidden") do
          SidebarTrigger()
          a(href: dashboard_path) { render Components::Logo.new(size: "size-6") }
        end
        flash_messages
        yield
      end
    end
  end
end
