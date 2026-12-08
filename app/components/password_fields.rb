# frozen_string_literal: true

# The new-password and confirmation fields, with server-side rule errors from a
# user's errors. Include it in a view and call `password_fields(user)` inside a form.
module Components::PasswordFields
  RULES_HINT = "At least 12 characters, with an uppercase letter, a lowercase letter, " \
               "a special character and 2 digits."

  private

  def password_fields(user)
    FormField do
      FormFieldLabel(for: "password") { "New password" }
      Input(type: :password, id: "password", name: "password", required: true, minlength: 12,
            autocomplete: "new-password")
      FormFieldHint { RULES_HINT }
      FormFieldError { user.errors.full_messages_for(:password).to_sentence }
    end
    FormField do
      FormFieldLabel(for: "password_confirmation") { "Confirm password" }
      Input(type: :password, id: "password_confirmation", name: "password_confirmation", required: true,
            minlength: 12, autocomplete: "new-password")
      FormFieldError { user.errors.full_messages_for(:password_confirmation).to_sentence }
    end
  end
end
