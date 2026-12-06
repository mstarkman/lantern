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
- **Sign-in:** tests never call WorkOS. `test/test_helper.rb` sets `ApplicationController.authkit_override` to `FakeAuthkit` (`test/support/fake_authkit.rb`), whose sign-in goes straight from `/auth/login` to the callback as user "Sam" (sam@example.com, WorkOS ID `user_sam`). That profile matches the `users(:sam)` fixture, so `current_user` is `users(:sam)`; destroy the fixture to test a first sign-in. To sign in as an admin, `users(:sam).update!(admin: true)` first (`users(:alex)` is an admin, but FakeAuthkit can't sign in as Alex). In an integration test, call `sign_in` to sign in. In a system test, `click_on "Sign in"`. For a session that needs refreshing, set `cookies[:wos_session] = "sealed:expired"`.
- **WorkOS profiles in jobs:** jobs never call WorkOS either. Before every test, `test/test_helper.rb` sets `ApplicationJob.workos_users_override` to a fresh `FakeWorkosUsers` (`test/support/fake_workos_users.rb`), which already holds Sam's profile. Get it with `ApplicationJob.workos_users_override`, add or change profiles with `put(id:, email:, first_name:, last_name:)`, make the next call raise with `fail_next(error)`, and check what was sent with `updates`. Tests that assert on jobs in a model test need `include ActiveJob::TestHelper`.

## General

- All fixtures in `test/fixtures/*.yml` load for every test (`fixtures :all` in `test/test_helper.rb`).
- Tests run in parallel (`parallelize(workers: :number_of_processors)`), so they must not depend on order or on shared state outside the database.
- Every test needs local Postgres running (see "Local database" in the root `CLAUDE.md`).
- System tests go in `test/system/`, subclass `ApplicationSystemTestCase`, and run under Selenium with headless Chrome at 1400x1400. `bin/rails test` skips them, so run `bin/rails test:system` separately. Screenshots from failures are saved to `tmp/screenshots/`.
- `test/application_system_test_case.rb` patches Capybara's Chrome reset (`ClearAppOriginOnReset`) because Capybara 3.40 sends a `*` origin that Chrome 158+ rejects. `test/system/browser_reset_test.rb` covers it. Remove both once a Capybara release fixes the reset.
- Tests for app-wide settings in `config/application.rb` go in `test/config/` (e.g. `image_processing_test.rb`).
- Tests for initializers go in `test/initializers/` (e.g. `generators_test.rb`). Tests for `lib/` code mirror its path: `lib/database/suffix.rb` → `test/lib/database/suffix_test.rb`, with class `Lantern::Database::SuffixTest`.
- Name test files after their subject (`app/models/foo.rb` → `test/models/foo_test.rb`).
