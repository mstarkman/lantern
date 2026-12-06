# The app's home page. There is no sign-in yet, so anyone can open it;
# once sign-in exists, this is where signed-in users land.
class HomeController < ApplicationController
  def show
    render Views::Home::Show.new
  end
end
