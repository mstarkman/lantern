require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]

  # Capybara 3.40 resets Chrome between tests with the CDP call
  # Storage.clearDataForOrigin(origin: "*"). Chrome 158 rejects "*" as an
  # invalid URL, so every system test errors in teardown. Clear the app
  # server's origin instead: it's the only origin these tests visit.
  # Remove this once Capybara stops sending "*".
  module ClearAppOriginOnReset
    private

    def execute_cdp(cmd, params = {})
      server = Capybara.current_session.server
      if cmd == "Storage.clearDataForOrigin" && params[:origin] == "*" && server
        super(cmd, params.merge(origin: server.base_url))
      else
        super
      end
    end
  end
  Capybara::Selenium::Driver::ChromeDriver.prepend(ClearAppOriginOnReset)
end
