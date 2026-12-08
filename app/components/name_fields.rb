# frozen_string_literal: true

# The first- and last-name fields, with server-side errors from a user's errors.
# Include it in a view and call `name_fields(user)` inside a form.
module Components::NameFields
  private

  def name_fields(user)
    name_field(user, :first_name, "First name", "given-name")
    name_field(user, :last_name, "Last name", "family-name")
  end

  def name_field(user, attribute, label, autocomplete)
    FormField do
      FormFieldLabel(for: attribute.to_s) { label }
      Input(type: :text, id: attribute.to_s, name: attribute.to_s, required: true,
            autocomplete: autocomplete, value: user.public_send(attribute))
      FormFieldError { user.errors.full_messages_for(attribute).to_sentence }
    end
  end
end
