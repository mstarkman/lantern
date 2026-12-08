# frozen_string_literal: true

# The signed-in user's settings: their first and last name, and their color theme.
class Views::Settings::Edit < Views::Base
  include Phlex::Rails::Helpers::ContentFor
  include Components::NameFields

  def initialize(user:)
    @user = user
    super()
  end

  def view_template
    content_for(:title, "Settings · Lantern")

    render Components::Page.new(title: "Settings", width: :form) do
      Card do
        CardHeader do
          CardTitle { "Your profile" }
          # Users without a name are sent here from every other page
          # (SignedInController#require_name). The "Add your name" toast
          # closes after a few seconds, so the card says why too.
          if @user.name_missing?
            CardDescription(data: { name_required: true }) { "Add your first and last name to start using Lantern." }
          end
        end
        CardContent do
          RailsForm(action: settings_path, method: :patch, class: "space-y-6") do
            name_fields(@user)
            theme_field
            Button(type: :submit) { "Save" }
          end
        end
      end
    end
  end

  private

  THEMES = [
    [ "light", "Light", nil ],
    [ "dark", "Dark", nil ],
    [ "system", "System", "Match your device" ]
  ].freeze

  def theme_field
    FormField do
      FormFieldLabel { "Theme" }
      div(class: "space-y-2", role: "radiogroup") do
        THEMES.each do |value, label_text, hint|
          div(class: "flex items-center gap-2") do
            RadioButton(name: "theme", value: value, id: "theme_#{value}", checked: @user.theme == value)
            label(for: "theme_#{value}", class: "text-sm") do
              plain label_text
              span(class: "text-muted-foreground") { " (#{hint})" } if hint
            end
          end
        end
      end
      FormFieldError { @user.errors[:theme].first }
    end
  end
end
