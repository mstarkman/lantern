# frozen_string_literal: true

# The admin page. For now it holds "Sync WorkOS", which copies every
# user's email and names from WorkOS into Lantern (PullUsersFromWorkosJob).
class Views::Admin::Show < Views::Base
  include Phlex::Rails::Helpers::ContentFor
  include Phlex::Rails::Helpers::FormAuthenticityToken

  # user_count: how many users Lantern has.
  def initialize(user_count:)
    @user_count = user_count
  end

  def view_template
    content_for(:title, "Admin · Lantern")

    div(class: "space-y-8") do
      h1(class: "text-3xl font-bold tracking-tight") { "Admin" }

      Card(class: "max-w-xl") do
        CardHeader do
          CardTitle { "WorkOS users" }
          CardDescription do
            "Copy names and email addresses from WorkOS into Lantern for all " \
              "#{@user_count} #{@user_count == 1 ? "user" : "users"}, replacing Lantern's copies. " \
              "Use it after changing users in the WorkOS dashboard."
          end
        end
        CardFooter do
          form(action: admin_workos_sync_path, method: "post") do
            input(type: "hidden", name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
            Button(type: :submit) { "Sync WorkOS" }
          end
        end
      end
    end
  end
end
