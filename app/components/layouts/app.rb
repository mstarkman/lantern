# frozen_string_literal: true

# The layout for signed-in pages. SignedInController uses it. A full-height
# sidebar (Components::AppSidebar) sits beside the page; on small screens it
# slides out from a trigger in a thin top bar.
class Components::Layouts::App < Components::Layouts::Base
  private

  def theme = Current.user.theme

  def page(&)
    SidebarWrapper do
      render Components::AppSidebar.new(user: Current.user, current_path: view_context.request.path)
      SidebarInset do
        div(class: "flex h-12 items-center border-b px-4 md:hidden") { SidebarTrigger() }
        flash_messages
        yield
      end
    end
  end
end
