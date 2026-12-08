# frozen_string_literal: true

# The signed-in dashboard. There are no budgets yet, so it says what's coming.
class Views::Dashboards::Show < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def view_template
    content_for(:title, "Dashboard · Lantern")

    render Components::Page.new(title: "Dashboard") do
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
