# frozen_string_literal: true

# The settings page: a form for the signed-in user's email, first name and
# last name. Saving them also changes them in WorkOS (PushUserToWorkosJob).
class Views::Settings::Show < Views::Base
  include Phlex::Rails::Helpers::ContentFor
  include Phlex::Rails::Helpers::FormAuthenticityToken

  # user: the signed-in User, with any validation errors from saving.
  def initialize(user:)
    @user = user
  end

  def view_template
    content_for(:title, "Settings · Lantern")

    div(class: "space-y-8") do
      div(class: "space-y-2") do
        h1(class: "text-3xl font-bold tracking-tight") { "Settings" }
        p(class: "text-muted-foreground") { "Your name and the email you sign in with." }
      end

      Card(class: "max-w-xl") do
        CardHeader do
          CardTitle { "Profile" }
          CardDescription { "Changes here also apply to your sign-in account." }
        end
        CardContent { profile_form }
      end
    end
  end

  private

  def profile_form
    Form(action: settings_path, method: "post", class: "space-y-6") do
      input(type: "hidden", name: "_method", value: "patch", autocomplete: "off")
      input(type: "hidden", name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")

      field(:first_name, "First name", autocomplete: "given-name")
      field(:last_name, "Last name", autocomplete: "family-name")
      field(:email, "Email", type: :email, autocomplete: "email",
        hint: "You'll sign in with this address from now on.")

      Button(type: :submit) { "Save" }
    end
  end

  def field(name, label, type: :text, autocomplete: nil, hint: nil)
    id = "user_#{name}"
    errors = @user.errors.full_messages_for(name)

    FormField do
      FormFieldLabel(for: id) { label }
      Input(type:, id:, name: "user[#{name}]", value: @user.public_send(name), required: true, autocomplete:,
        aria: { invalid: errors.any?.to_s })
      FormFieldHint { hint } if hint
      if errors.any?
        FormFieldError { errors.to_sentence }
      else
        FormFieldError()
      end
    end
  end
end
