class LandingController < ApplicationController
  allow_unauthenticated_access

  def index
    render Views::Landing::Index.new
  end
end
