# The app's home page. It is public for now; sign-in will be required in the next task.
class HomeController < ApplicationController
  allow_unauthenticated_access

  def show
    render Views::Home::Show.new
  end
end
