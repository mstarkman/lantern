# Test conventions

## Use only built-in testing tools

Always use Minitest. Test classes subclass `ActiveSupport::TestCase`, `ActionDispatch::IntegrationTest`, or `ApplicationSystemTestCase`. Write tests with what Minitest and Rails already provide. Don't add test gems (RSpec, FactoryBot, Mocha, WebMock, VCR, Shoulda, minitest-mock, etc.) or suggest them unless the user asks for one.

- **Data:** fixtures in `test/fixtures/*.yml`. For one-off records, call `Model.create!` inside the test.
- **Assertions:** Minitest assertions plus Rails' `assert_difference`, `assert_changes`, `assert_no_changes`, `assert_response`, `assert_redirected_to`, `assert_select`, and `assert_dom`.
- **Time:** `travel_to`, `freeze_time`, `travel` (ActiveSupport::Testing::TimeHelpers).
- **Jobs and mail:** `assert_enqueued_with`, `perform_enqueued_jobs` (ActiveJob::TestHelper), `assert_emails`, `assert_enqueued_email_with` (ActionMailer::TestHelper).
- **Stubbing:** this bundle has Minitest 6, which no longer includes `Minitest::Mock` or `Object#stub`. Use `stub_const` for constants. For other dependencies, prefer passing a collaborator in (a keyword argument with a default) and handing the test a small fake object. If that isn't possible, override the method with `define_singleton_method` on the specific object, and restore it in an `ensure` block.
  - `Minitest::Mock` and `Object#stub` now live in the separate `minitest-mock` gem, which isn't installed. It was deliberately left out. Only propose it if the `define_singleton_method`/`ensure` pattern starts repeating across many tests, and ask the user before adding it. It's still Minitest, so it doesn't break the Minitest-only rule.
- **HTTP to outside services:** wrap the call in a class of our own and give tests a fake of that class. Don't stub at the network level.

## Signing in

- Fixtures: `users(:admin)` (me@markstarkman.com, Mark Starkman) and `users(:member)` (member@markstarkman.com, Morgan Member). Both have the password `Foobarbaz!12`. `users(:invitee)` (invitee@example.com, no name) is invited and hasn't accepted (`invitation_sent_at` set); its password is the placeholder `placeholderAa!12`, and it can't sign in. Build its link with `users(:invitee).generate_token_for(:invitation)`.
- Budgets: `budgets(:household)` is shared by `users(:admin)` (membership `budget_memberships(:household_admin)`, access level `admin`) and `users(:member)` (`budget_memberships(:household_member)`, `normal`). `users(:invitee)` has no budgets. `budget_requests(:groceries)` (requested by `member`, December 2026, $450, incomplete, with a rich-text description), `budget_requests(:car_registration)` (`admin`, December 2026, $89.50, completed), `budget_requests(:holiday_gifts)` (`member`, December 2026, $600, incomplete, with a description) and `budget_requests(:vacation_deposit)` (`admin`, January 2027, $1,200, completed) belong to `budgets(:household)`. The fixtures are dated December 2026 and January 2027, so tests that depend on "this month" call `travel_to Time.zone.local(2026, 12, 8, 12)` in `setup`. `budgets(:vacation_fund)` has one member, `users(:admin)` (`budget_memberships(:vacation_fund_admin)`, `admin`), so `users(:member)` gets a 404 on its page. It has no requests.
- A signed-in user without a name is redirected to Settings from every other signed-in page. To test that, clear a fixture's name with `users(:member).update_columns(first_name: nil)`.
- Integration tests: `sign_in_as(user)` and `sign_out` from `test/test_helpers/session_test_helper.rb`.
- System tests: `sign_in_through_form(email)` (password defaults to `Foobarbaz!12`), defined in `test/application_system_test_case.rb`.

## General

- All fixtures in `test/fixtures/*.yml` load for every test (`fixtures :all` in `test/test_helper.rb`).
- Tests run in parallel (`parallelize(workers: :number_of_processors)`), so they must not depend on order or on shared state outside the database.
- System tests go in `test/system/`, subclass `ApplicationSystemTestCase`, and run under Selenium with headless Chrome at 1400x1400. `bin/rails test` skips them, so run `bin/rails test:system` separately. Screenshots from failures are saved to `tmp/screenshots/`.
- `test/application_system_test_case.rb` patches Capybara's Chrome reset (`ClearAppOriginOnReset`) because Capybara 3.40 sends a `*` origin that Chrome 158+ rejects. `test/system/browser_reset_test.rb` covers it. Remove both once a Capybara release fixes the reset.
- Tests about routes go in `test/routing/` (e.g. `routes_test.rb`, which checks that every app route points at an action its controller has).
- Tests for app-wide settings in `config/application.rb` go in `test/config/` (e.g. `image_processing_test.rb`).
- Tests for initializers go in `test/initializers/` (e.g. `generators_test.rb`). Tests for `lib/` code mirror its path: `lib/bank_import/csv_reader.rb` → `test/lib/bank_import/csv_reader_test.rb`, with class `Lantern::BankImport::CsvReaderTest`.
- Name test files after their subject (`app/models/foo.rb` → `test/models/foo_test.rb`).
