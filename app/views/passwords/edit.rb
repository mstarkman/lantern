# frozen_string_literal: true

# Chooses a new password from a reset link. Re-rendered with rule errors on failure.
class Views::Passwords::Edit < Views::Base
  include Phlex::Rails::Helpers::ContentFor
  include Components::PasswordFields

  def initialize(token:, user:)
    @token = token
    @user = user
    super()
  end

  def view_template
    content_for(:title, "Choose a new password · Lantern")

    Card(class: "mx-auto mt-16 max-w-sm") do
      CardHeader { CardTitle { "Choose a new password" } }
      CardContent do
        RailsForm(action: password_path(@token), method: :put, class: "space-y-6") do
          password_fields(@user)
          Button(type: :submit, class: "w-full") { "Save password" }
        end
      end
    end
  end
end
