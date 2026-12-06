# Base class for every page that requires sign-in. ApplicationController
# already requires authentication; this adds the signed-in layout.
class SignedInController < ApplicationController
  layout -> { Components::Layouts::App }
end
