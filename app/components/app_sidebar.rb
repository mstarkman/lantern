# frozen_string_literal: true

# The full-height sidebar on every signed-in page (Layouts::App): Dashboard at
# the top, and at the bottom the user's avatar and name, which open a menu
# (upward) with Settings, Manage users and Manage budgets for admins, and Sign
# out.
class Components::AppSidebar < Components::Base
  def initialize(user:, current_path:)
    @user = user
    @current_path = current_path
    super()
  end

  def view_template
    Sidebar(collapsible: :offcanvas) do
      SidebarHeader do
        a(href: dashboard_path, class: "px-2 py-1") { render Components::Logo.new(wordmark: true) }
      end
      SidebarContent do
        SidebarGroup do
          SidebarMenu do
            SidebarMenuItem do
              SidebarMenuButton(as: :a, href: dashboard_path, active: @current_path == dashboard_path) do
                Lucide::LayoutDashboard()
                span { "Dashboard" }
              end
            end
          end
        end
      end
      SidebarFooter { user_menu }
    end
  end

  private

  def user_menu
    DropdownMenu(options: { placement: "top-start" }, class: "w-full") do
      DropdownMenuTrigger(class: "w-full") do
        SidebarMenuButton(size: :lg) do
          Avatar(size: :sm) { AvatarFallback(class: "bg-sidebar-primary text-sidebar-primary-foreground") { @user.initials } }
          div(class: "grid min-w-0 flex-1 text-left leading-tight") do
            span(class: "truncate font-medium") { @user.full_name }
            span(class: "truncate text-xs text-muted-foreground") { @user.email_address } unless @user.name_missing?
          end
          Lucide::ChevronsUpDown(class: "ml-auto")
        end
      end
      DropdownMenuContent do
        DropdownMenuItem(href: edit_settings_path, class: "gap-2") do
          Lucide::Settings(class: "size-4")
          span { "Settings" }
        end
        if @user.admin?
          DropdownMenuItem(href: admin_users_path, class: "gap-2") do
            Lucide::Users(class: "size-4")
            span { "Manage users" }
          end
          DropdownMenuItem(href: admin_budgets_path, class: "gap-2") do
            Lucide::Wallet(class: "size-4")
            span { "Manage budgets" }
          end
        end
        DropdownMenuSeparator()
        DropdownMenuItem(as: :div, class: "p-0") do
          RailsForm(action: session_path, method: :delete, class: "w-full") do
            Button(type: :submit, variant: :ghost, class: "w-full justify-start gap-2 px-2 font-normal") do
              Lucide::LogOut(class: "size-4")
              span { "Sign out" }
            end
          end
        end
      end
    end
  end
end
