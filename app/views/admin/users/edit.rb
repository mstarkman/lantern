# frozen_string_literal: true

# Admin page: edit one user. Active users have a name and an email; invited
# users only an email (they enter their name when they accept).
class Views::Admin::Users::Edit < Views::Base
  include Phlex::Rails::Helpers::ContentFor
  include Components::NameFields

  def initialize(user:)
    @user = user
    super()
  end

  def view_template
    content_for(:title, "Edit user · Lantern")

    div(class: "mx-auto w-full max-w-6xl space-y-8 px-6 py-10") do
      h1(class: "text-3xl font-bold tracking-tight") { "Edit user" }

      Card(class: "max-w-xl") do
        CardHeader do
          CardTitle { @user.email_address_was || @user.email_address }
          CardDescription { "Changing the email sends a fresh invitation to the new address." } if @user.invited?
        end
        CardContent do
          RailsForm(action: admin_user_path(@user), method: :patch, class: "space-y-6") do
            name_fields(@user) unless @user.invited?
            email_field
            div(class: "flex gap-2") do
              Button(type: :submit) { "Save" }
              Link(href: admin_users_path, variant: :outline) { "Cancel" }
            end
          end
        end
      end
    end
  end

  private

  def email_field
    FormField do
      FormFieldLabel(for: "email_address") { "Email address" }
      Input(type: :email, id: "email_address", name: "email_address", required: true,
            autocomplete: "off", value: @user.email_address)
      FormFieldError { @user.errors.full_messages_for(:email_address).to_sentence }
    end
  end
end
