# Base controller for pages that need a signed-in user. Anyone else is sent
# to sign in. Renders inside the authenticated layout.
class AuthenticatedController < ApplicationController
  layout -> { Components::Layouts::Authenticated }

  before_action :require_sign_in
end
