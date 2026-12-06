# frozen_string_literal: true

# A RubyUI::Form that behaves like Rails' form_with: it adds the CSRF token and,
# for PATCH, PUT and DELETE, a hidden _method input (the <form> itself posts).
class Components::RailsForm < Components::Base
  include Phlex::Rails::Helpers::FormAuthenticityToken

  OVERRIDE_METHODS = %i[patch put delete].freeze

  def initialize(action:, method: :post, **attrs)
    @action = action
    @method = method.to_sym
    @attrs = attrs
    super()
  end

  def view_template(&)
    form_method = @method == :get ? "get" : "post"
    render RubyUI::Form.new(action: @action, method: form_method, **@attrs) do
      unless @method == :get
        input(type: "hidden", name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      end
      input(type: "hidden", name: "_method", value: @method.to_s) if OVERRIDE_METHODS.include?(@method)
      yield if block_given?
    end
  end
end
