# frozen_string_literal: true

# The page users land on after signing in. There are no budgets yet, so it
# greets the user and says what's coming.
class Views::Home::Show < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  # user: the signed-in user's WorkOS profile (a Hash with string keys).
  def initialize(user:)
    @user = user
  end

  def view_template
    content_for(:title, "Home · Lantern")

    div(class: "space-y-8") do
      div(class: "space-y-2") do
        h1(class: "text-3xl font-bold tracking-tight") { "Welcome, #{name}" }
        p(class: "text-muted-foreground") { "You're signed in to Lantern." }
      end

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

  private

  def name = @user["first_name"].presence || @user["email"]
end
