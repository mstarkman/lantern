class LandingController < ApplicationController
  def index
    render Views::Landing::Index.new
  end
end
