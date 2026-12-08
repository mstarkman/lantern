# frozen_string_literal: true

# Sets the name and password for an invited user from their invitation link. Re-rendered with rule errors on failure.
class Views::Invitations::Edit < Views::Base
  include Phlex::Rails::Helpers::ContentFor
  include Components::NameFields
  include Components::PasswordFields

  def initialize(token:, user:)
    @token = token
    @user = user
    super()
  end

  def view_template
    content_for(:title, "Set up your account · Lantern")

    Card(class: "mx-auto mt-16 max-w-sm") do
      CardHeader do
        CardTitle { "Set up your account" }
        p(class: "text-sm text-muted-foreground") { "Signing in as #{@user.email_address}" }
      end
      CardContent do
        RailsForm(action: invitation_path(@token), method: :patch, class: "space-y-6") do
          name_fields(@user)
          password_fields(@user)
          Button(type: :submit, class: "w-full") { "Save and sign in" }
        end
      end
    end
  end
end
