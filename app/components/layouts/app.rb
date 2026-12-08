# frozen_string_literal: true

# The layout for signed-in pages. SignedInController uses it. A full-height
# sidebar (Components::AppSidebar) sits beside the page; on small screens it
# slides out from a trigger in a thin top bar, beside the logo. Flash
# messages show as RubyUI toasts (top center) instead of inline alerts.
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
        yield
      end
      flash_toasts
    end
  end

  # Each flash message as a toast: notice is :info, alert is :warning
  # (RubyUI::Toast::FLASH_VARIANTS). ToastRegion marks itself
  # data-turbo-permanent, so Turbo would keep the previous page's region and
  # drop the new page's flash after a redirect; turbo_permanent: false turns
  # that off so each page renders its own toasts.
  #
  # Below md, the toasts start under the h-12 top bar (max-md:top-12!) so they
  # never cover the sidebar trigger. From md up, the desktop sidebar is always
  # open, so the toasts center on the area beside it (where Components::Page
  # centers forms and tables), not on the window: half the sidebar's width to
  # the right. --sidebar-width is set on SidebarWrapper, which is why the region
  # renders inside it. The region's own data-[position] top-0 and left-1/2 are
  # more specific, hence the !important.
  def flash_toasts
    ToastRegion(
      position: :top_center,
      flash: flash,
      class: "max-md:top-12! md:left-[calc(50%+var(--sidebar-width)/2)]!",
      data: { turbo_permanent: false }
    )
  end
end
