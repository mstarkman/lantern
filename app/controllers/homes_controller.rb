# The app's home page. It requires sign-in (see SignedInController).
class HomesController < SignedInController
  def show
    render Views::Homes::Show.new
  end
end
