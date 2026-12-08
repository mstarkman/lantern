# frozen_string_literal: true

# The signed-in user's settings: their first and last name.
class Views::Settings::Edit < Views::Base
  include Phlex::Rails::Helpers::ContentFor
  include Components::NameFields

  def initialize(user:)
    @user = user
    super()
  end

  def view_template
    content_for(:title, "Settings · Lantern")

    div(class: "mx-auto max-w-6xl space-y-8 px-6 py-10") do
      h1(class: "text-3xl font-bold tracking-tight") { "Settings" }

      Card(class: "max-w-xl") do
        CardHeader do
          CardTitle { "Your name" }
        end
        CardContent do
          RailsForm(action: settings_path, method: :patch, class: "space-y-6") do
            name_fields(@user)
            Button(type: :submit) { "Save" }
          end
        end
      end
    end
  end
end
