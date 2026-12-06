# frozen_string_literal: true

# Asks for an email address to send a password reset link to.
class Views::Passwords::New < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def view_template
    content_for(:title, "Reset your password · Lantern")

    Card(class: "mx-auto mt-16 max-w-sm") do
      CardHeader { CardTitle { "Reset your password" } }
      CardContent do
        RailsForm(action: passwords_path, class: "space-y-6") do
          FormField do
            FormFieldLabel(for: "email_address") { "Email address" }
            Input(type: :email, id: "email_address", name: "email_address", required: true,
                  autofocus: true, autocomplete: "username")
            FormFieldError()
          end
          Button(type: :submit, class: "w-full") { "Send reset link" }
        end
      end
    end
  end
end
