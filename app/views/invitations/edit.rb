# frozen_string_literal: true

# Sets the password for an invited user from their invitation link. Re-rendered with rule errors on failure.
class Views::Invitations::Edit < Views::Base
  include Phlex::Rails::Helpers::ContentFor
  include Components::PasswordFields

  def initialize(token:, user:)
    @token = token
    @user = user
    super()
  end

  def view_template
    content_for(:title, "Set your password · Lantern")

    Card(class: "mx-auto mt-16 max-w-sm") do
      CardHeader do
        CardTitle { "Set your password" }
        p(class: "text-sm text-muted-foreground") { "Signing in as #{@user.email_address}" }
      end
      CardContent do
        RailsForm(action: invitation_path(@token), method: :patch, class: "space-y-6") do
          password_fields(@user)
          Button(type: :submit, class: "w-full") { "Set password and sign in" }
        end
      end
    end
  end
end
