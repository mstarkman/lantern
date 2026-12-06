# frozen_string_literal: true

# Signs the user out: a DELETE to /auth/logout with the CSRF token. Turbo
# is off for the form because sign-out redirects to WorkOS, another site.
class Components::SignOutButton < Components::Base
  include Phlex::Rails::Helpers::FormAuthenticityToken

  def view_template
    form(action: sign_out_path, method: "post", data: { turbo: "false" }) do
      input(type: "hidden", name: "_method", value: "delete", autocomplete: "off")
      input(type: "hidden", name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      Button(type: :submit, variant: :outline, size: :sm) { "Sign out" }
    end
  end
end
