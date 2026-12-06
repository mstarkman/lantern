# The app's home page. It requires sign-in (see SignedInController).
class HomeController < SignedInController
  def show
    render Views::Home::Show.new
  end
end
