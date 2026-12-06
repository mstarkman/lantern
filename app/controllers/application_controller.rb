# Base controller for every page. Pages that anyone can see use the public
# layout; controllers for signed-in pages inherit AuthenticatedController,
# which switches to the authenticated layout.
class ApplicationController < ActionController::Base
  include Authentication

  layout -> { Components::Layouts::Public }

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes
end
