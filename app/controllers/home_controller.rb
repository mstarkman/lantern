# The page users land on after signing in.
class HomeController < AuthenticatedController
  def show
    render Views::Home::Show.new(user: current_user)
  end
end
