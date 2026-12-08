# frozen_string_literal: true

# The signed-in dashboard. There are no budgets yet, so it says what's coming.
class Views::Dashboards::Show < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def view_template
    content_for(:title, "Dashboard · Lantern")

    div(class: "mx-auto w-full max-w-6xl space-y-8 px-6 py-10") do
      h1(class: "text-3xl font-bold tracking-tight") { "Dashboard" }

      Card(class: "max-w-xl") do
        CardHeader do
          CardTitle { "Your budget" }
          CardDescription do
            "Tracking spending and planning a month are on the way. They'll show up here."
          end
        end
      end
    end
  end
end
