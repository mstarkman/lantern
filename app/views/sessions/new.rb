# frozen_string_literal: true

# The sign-in page.
class Views::Sessions::New < Views::Base
  include Phlex::Rails::Helpers::ContentFor

  def initialize(email_address: nil)
    @email_address = email_address
    super()
  end

  def view_template
    content_for(:title, "Sign in · Lantern")

    Card(class: "mx-auto mt-16 max-w-sm") do
      CardHeader { CardTitle { "Sign in" } }
      CardContent do
        RailsForm(action: session_path, class: "space-y-6") do
          FormField do
            FormFieldLabel(for: "email_address") { "Email address" }
            Input(type: :email, id: "email_address", name: "email_address", required: true,
                  autofocus: true, autocomplete: "username", value: @email_address)
            FormFieldError()
          end
          FormField do
            FormFieldLabel(for: "password") { "Password" }
            Input(type: :password, id: "password", name: "password", required: true,
                  autocomplete: "current-password")
            FormFieldError()
          end
          Button(type: :submit, class: "w-full") { "Sign in" }
        end
      end
      CardFooter do
        Link(href: new_password_path) { "Forgot password?" }
      end
    end
  end
end
