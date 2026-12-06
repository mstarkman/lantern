# Invite-only Authentication Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Each task is sized for one Sonnet-level subagent. Run tasks in order: each task builds on the one before it.

**Goal:** Invite-only email/password sign-in for Lantern. It uses the Rails 8.1 authentication generator, RubyUI/Phlex views, a console-only admin flag, admin email invitations, development seed users, and Mailpit in `bin/dev`.

**Architecture:** The generator's `User`/`Session`/`Current` models and `Authentication` concern do sign-in and password reset. Its ERB page views are replaced by Phlex views. An invite is state on `User` (`invitation_sent_at`, `invitation_accepted_at`). The emailed link carries a signed `generates_token_for :invitation` token, so no tokens are stored in the database. Signed-in pages use a new `Components::Layouts::App` layout. Public pages keep `Components::Layouts::Public`.

**Tech Stack:** Rails 8.1.4, Ruby 4.0.10, PostgreSQL 18, phlex-rails 2.4, RubyUI 1.6 components, bcrypt, Minitest + fixtures, Selenium system tests, Mailpit (Homebrew binary).

**Spec:** `docs/superpowers/specs/2026-12-06-invite-only-auth-design.md`. Read it before starting any task.

## Global Constraints

- Read the root `CLAUDE.md`, `app/components/CLAUDE.md` and `test/CLAUDE.md` before starting any task. They are binding.
- Work in the main checkout. No git worktrees. Never commit to `main`. Never force-push or rebase a pushed branch. Never merge a PR.
- Tests: Minitest and fixtures only. No new test gems. No `Minitest::Mock` or `Object#stub`.
- New dependencies allowed: `bcrypt` (the generator enables it) and Mailpit (Homebrew). Nothing else.
- Every page view is a Phlex class under `app/views/<controller>/<action>.rb` built from RubyUI components. Only mailer templates are ERB.
- Search file contents with `rg` via Bash, never `grep`.
- Password rules, with this exact error copy (full message is prefixed with "Password "): at least 12 characters (`must be at least 12 characters`), one uppercase letter (`must include an uppercase letter`), one lowercase letter (`must include a lowercase letter`), one special character, meaning any character that isn't a letter or digit (`must include a special character`), and at least 2 digits (`must include at least 2 digits`).
- Seed and fixture password: `Foobarbaz!12`.
- Seed users (development only): `me@markstarkman.com` (admin) and `member@markstarkman.com` (not admin).
- Invite link lifetime: 7 days. Invitation subject: `You're invited to Lantern`. Mailer `from`: `Lantern <no-reply@markstarkman.com>`.
- Mailpit: SMTP `127.0.0.1:1025`, web UI `127.0.0.1:8025`.
- Use status `:unprocessable_content` (422) when a form re-renders with errors.
- Before every commit: `bin/rubocop` (no offenses) and `bin/rails test` (0 failures, 0 errors). Before opening each PR, also run `bin/rails test:system`, `bin/brakeman --no-pager` and `bin/bundler-audit`. Postgres must be running (`pgrep -fl "postgres -D"`, else `mise run db:start`).
- Commit messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. PR bodies end with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.

## PR screenshots

Every PR that changes UI (PR 2 and PR 3) shows a screenshot of each page and state it adds or changes, so Mark can review the UI from the PR.

- **How:** a throwaway Capybara script at `tmp/pr_screenshots_test.rb` (git ignores `tmp/`, so it's never committed). It subclasses `ApplicationSystemTestCase` (headless Chrome, 1400x1400, fixtures loaded), visits each page, and calls `page.save_screenshot(Rails.root.join("tmp/pr-screenshots/<pr-dir>/<NN>-<name>.png"), full: true)`. Run it with `bin/rails test tmp/pr_screenshots_test.rb`.
- **Where they're hosted:** an orphan branch `pr-screenshots` that is never merged, with one folder per PR (`auth-2-sign-in/`, `auth-3-invitations/`).
  - First time only (when `git ls-remote --heads origin pr-screenshots` prints nothing, and with a clean working tree): `git switch --orphan pr-screenshots && git commit --allow-empty -m "PR screenshots (never merged)" && git push -u origin pr-screenshots && git switch -`.
  - Upload each PNG through the GitHub API so the working tree is never touched: `gh api -X PUT "repos/{owner}/{repo}/contents/<pr-dir>/<file>" -f message="Screenshots for <pr-dir>" -f branch=pr-screenshots -f content="$(base64 -i <png>)"`. When replacing an existing file, add `-f sha=$(gh api "repos/{owner}/{repo}/contents/<pr-dir>/<file>?ref=pr-screenshots" -q .sha)`.
- **In the PR body:** a `## Screenshots` section with one `### <page – state>` heading and `![<page – state>](https://github.com/{owner}/{repo}/blob/pr-screenshots/<pr-dir>/<file>?raw=true)` per image. Get `{owner}/{repo}` with `gh repo view --json nameWithOwner -q .nameWithOwner`.
- **After review changes** that affect UI, re-run the script, re-upload (with `sha`), and keep the same URLs.

## Review Focus

1. **Blank password on reset or accept.** `has_secure_password` ignores `password = ""`. A blank form submission would then "succeed" without setting a password, and an invite would be marked accepted. Expected: a blank password fails with "Password can't be blank" and nothing changes. Pinned in Task 3 (`User#change_password`) and Task 11.
2. **Two resends within the same second.** If the token embeds `invitation_sent_at.to_i`, the earlier link would stay valid. Expected: every resend invalidates every earlier link. Pinned in Task 8 (token uses `invitation_sent_at&.iso8601(6)`), tested in Task 9.
3. **Email case and whitespace on invite.** If `" New@Example.com "` is invited after `new@example.com`, it should be treated as the same person (resend), not cause a uniqueness crash. Pinned in Task 9.
4. **Invited user tries to sign in or reset a password.** Expected: the generic failure messages, no email, no session. Pinned in Tasks 5 and 11.
5. **Signed-in non-admin pokes `/admin/invitations`, or POSTs to it directly.** Expected: 404 for GET and POST, and no user is created. Pinned in Task 10.

---

## PR 1: Mailpit in `bin/dev` (branch `auth-1-mailpit`, base `main`)

### Task 1: Mailpit runs with `bin/dev` and receives development mail

**Files:**
- Create: `test/config/mailpit_test.rb`
- Modify: `Procfile.dev`, `config/environments/development.rb:34-41`, `bin/setup`, `README.md`, `CLAUDE.md`
- Add to git: `docs/superpowers/specs/2026-12-06-invite-only-auth-design.md`, `docs/superpowers/plans/2026-12-06-invite-only-auth.md`

**Interfaces:**
- Produces: development Action Mailer delivers over SMTP to `127.0.0.1:1025`. Later tasks rely on mail being viewable at http://localhost:8025.

- [ ] **Step 1: Create the branch**

Run: `git switch -c auth-1-mailpit main`
Expected: `Switched to a new branch 'auth-1-mailpit'`

- [ ] **Step 2: Write the failing test** (`test/config/mailpit_test.rb`). The test env can't load development config, so it reads the files.

```ruby
require "test_helper"

class MailpitConfigTest < ActiveSupport::TestCase
  test "bin/dev starts mailpit" do
    procfile = Rails.root.join("Procfile.dev").read
    assert_match(/^mail: mailpit --smtp 127\.0\.0\.1:1025 --listen 127\.0\.0\.1:8025$/, procfile)
  end

  test "development delivers mail to mailpit over smtp" do
    config = Rails.root.join("config/environments/development.rb").read
    assert_match(/config\.action_mailer\.delivery_method = :smtp/, config)
    assert_match(/smtp_settings = \{ address: "127\.0\.0\.1", port: 1025 \}/, config)
    assert_match(/config\.action_mailer\.raise_delivery_errors = true/, config)
  end
end
```

- [ ] **Step 3: Run it and confirm it fails**

Run: `bin/rails test test/config/mailpit_test.rb`
Expected: 2 failures.

- [ ] **Step 4: Implement**
  - `Procfile.dev`: append the line `mail: mailpit --smtp 127.0.0.1:1025 --listen 127.0.0.1:8025`.
  - `config/environments/development.rb`: change `raise_delivery_errors` to `true`, and add `config.action_mailer.delivery_method = :smtp` and `config.action_mailer.smtp_settings = { address: "127.0.0.1", port: 1025 }`. Each gets a one-line comment saying Mailpit (from `bin/dev`) catches the mail and the inbox is http://localhost:8025.
  - `bin/setup`: inside the existing `unless ARGV.include?("--skip-server")` block, before `exec "bin/dev"`, add a `== Checking Mailpit ==` step. If `system("command -v mailpit", out: File::NULL)` fails, run `system! "brew install mailpit"` on macOS when brew exists (same pattern as the libvips check). Otherwise `abort` with "Mailpit is missing. Install it (macOS: `brew install mailpit`, others: https://mailpit.axllent.org/docs/install/) and run bin/setup again."

- [ ] **Step 5: Run it and confirm it passes**

Run: `bin/rails test test/config/mailpit_test.rb`
Expected: 2 runs, 0 failures.

- [ ] **Step 6: Manual check.** Run `brew install mailpit` if `command -v mailpit` prints nothing. Then run `bin/rails runner -e development 'ActionMailer::Base.mail(from: "a@b.c", to: "d@e.f", subject: "ping", body: "x").deliver_now'` with `mailpit --smtp 127.0.0.1:1025 --listen 127.0.0.1:8025` running in the background. Then `curl -s http://127.0.0.1:8025/api/v1/messages | rg -o '"Subject":"ping"'` should print `"Subject":"ping"`. Stop the background mailpit afterwards.

- [ ] **Step 7: Docs**
  - `README.md`: add Mailpit to Prerequisites (bin/setup installs it on macOS), add `mail` to the "What `bin/dev` runs" list ("Mailpit: catches every email the app sends in development; read them at http://localhost:8025").
  - `CLAUDE.md`: under Stack, add one bullet: "Development email goes to Mailpit (started by `bin/dev`, `Procfile.dev`): SMTP on 127.0.0.1:1025, inbox at http://localhost:8025. Tests use the `:test` delivery method."

- [ ] **Step 8: Checks and commit**

Run: `bin/rubocop && bin/rails test`
Expected: no offenses, 0 failures, 0 errors.

```bash
git add Procfile.dev config/environments/development.rb bin/setup test/config/mailpit_test.rb README.md CLAUDE.md docs/superpowers
git commit -m "Start Mailpit with bin/dev and send development mail to it"
```

### Task 2: Open PR 1

- [ ] **Step 1:** Run `bin/brakeman --no-pager` and `bin/bundler-audit`. Expected: no warnings, no vulnerabilities.
- [ ] **Step 2:** `git push -u origin auth-1-mailpit`, then `gh pr create --base main --title "Start Mailpit with bin/dev" --body ...`. The body has Summary, Assumptions and options (Mailpit binary via Homebrew, `raise_delivery_errors = true` in dev, and the design and plan docs included here), Verification (commands and results), and Docs (README, CLAUDE.md). Record the PR number as `<PR1>`.

---

## PR 2: Sign-in with the Rails generator and RubyUI views (branch `auth-2-sign-in`, base `auth-1-mailpit`)

### Task 3: Run the generator; `User` password rules

**Files:**
- Generated (keep): `app/models/{user,session,current}.rb`, `app/controllers/concerns/authentication.rb`, `app/controllers/{sessions,passwords}_controller.rb`, `app/channels/application_cable/connection.rb`, `app/mailers/passwords_mailer.rb`, `app/views/passwords_mailer/reset.{html,text}.erb`, `db/migrate/*_create_users.rb`, `db/migrate/*_create_sessions.rb`, `test/test_helpers/session_test_helper.rb`, `test/mailers/previews/passwords_mailer_preview.rb`, Gemfile/Gemfile.lock (bcrypt)
- Generated (delete): `app/views/sessions/new.html.erb`, `app/views/passwords/new.html.erb`, `app/views/passwords/edit.html.erb` (replaced by Phlex in Tasks 5–6)
- Modify: `app/models/user.rb`, `test/fixtures/users.yml`, `test/models/user_test.rb`

**Interfaces:**
- Produces:
  - `User` with `has_secure_password`, `has_many :sessions`, email normalization (generator).
  - `validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }`.
  - `User::PASSWORD_RULE_MESSAGES` is not needed. Errors are added as `errors.add(:password, "<exact copy from Global Constraints>")`, one per failing rule, only when `password.present?`.
  - `User#change_password(password:, password_confirmation:) -> Boolean`. If `password.blank?`, it adds `errors.add(:password, :blank)` and returns `false`. Otherwise it assigns both and returns `save`.
  - Fixtures `users(:admin)` (`me@markstarkman.com`), `users(:member)` (`member@markstarkman.com`), both with password `Foobarbaz!12`. (The `admin` column arrives in Task 8. Until then the fixture is just named `admin`.)
  - The generated test helper `sign_in_as(user)` / `sign_out` for integration tests.

- [ ] **Step 1: Create the branch:** `git switch -c auth-2-sign-in auth-1-mailpit`
- [ ] **Step 2: Generate:** `bin/rails generate authentication`, then `bin/rails db:migrate`. Expected: `db/schema.rb` now has `users` and `sessions`. The Gemfile has `gem "bcrypt"` uncommented.
- [ ] **Step 3: Delete the three generated page ERB files** listed above. Keep the mailer ERB.
- [ ] **Step 4: Replace `test/fixtures/users.yml`:**

```yaml
<% password_digest = BCrypt::Password.create("Foobarbaz!12") %>

admin:
  email_address: me@markstarkman.com
  password_digest: <%= password_digest %>

member:
  email_address: member@markstarkman.com
  password_digest: <%= password_digest %>
```

- [ ] **Step 5: Write failing tests** in `test/models/user_test.rb`. Keep the generated normalization test and add:

```ruby
VALID = "Foobarbaz!12"

def user_with(password)
  User.new(email_address: "new@example.com", password: password, password_confirmation: password)
end

test "a password meeting every rule is valid" do
  assert user_with(VALID).valid?
end

test "password rules each report their own error" do
  {
    "Fb!12abc"      => "Password must be at least 12 characters",
    "foobarbaz!123" => "Password must include an uppercase letter",
    "FOOBARBAZ!123" => "Password must include a lowercase letter",
    "Foobarbaz1234" => "Password must include a special character",
    "Foobarbaz!!1x" => "Password must include at least 2 digits"
  }.each do |password, message|
    user = user_with(password)
    assert_not user.valid?, password
    assert_includes user.errors.full_messages, message, password
  end
end

test "rules are skipped when no new password is given" do
  user = users(:member)
  assert user.update(email_address: "renamed@markstarkman.com")
end

test "email address must look like an email" do
  user = user_with(VALID)
  user.email_address = "not-an-email"
  assert_not user.valid?
end

test "change_password rejects a blank password and changes nothing" do
  user = users(:member)
  assert_no_changes -> { user.reload.password_digest } do
    assert_not user.change_password(password: "", password_confirmation: "")
  end
  assert_includes user.errors.full_messages, "Password can't be blank"
end

test "change_password rejects a mismatch" do
  assert_not users(:member).change_password(password: VALID, password_confirmation: "Other!pass12")
end

test "change_password sets a valid password" do
  user = users(:member)
  assert user.change_password(password: "Newpassword!34", password_confirmation: "Newpassword!34")
  assert user.reload.authenticate("Newpassword!34")
end
```

- [ ] **Step 6:** Run `bin/rails test test/models/user_test.rb`. Expected: failures for the rule, email and `change_password` tests.
- [ ] **Step 7: Implement** the validations, the private `password_meets_rules` method (`validate :password_meets_rules, if: -> { password.present? }`), and `change_password` in `app/models/user.rb`. Digits are counted with `password.count("0-9")`. Special means `password.match?(/[^A-Za-z0-9]/)`.
- [ ] **Step 8:** Run `bin/rails test test/models/user_test.rb`. Expected: all pass. The generated controller tests may fail now. They are rewritten in Tasks 5–6, so run only the model test here.
- [ ] **Step 9: Commit:** `git add -A && git commit -m "Generate Rails authentication; add password rules to User"` (rubocop must pass first: `bin/rubocop -a` then `bin/rubocop`).

### Task 4: RubyUI form components and a Rails-aware form wrapper

**Files:**
- Generated: `app/components/ruby_ui/form/*`, `app/components/ruby_ui/input/*`, `app/components/ruby_ui/table/*`, and any Stimulus controllers and importmap pins the generator adds
- Create: `app/components/rails_form.rb`, `test/components/rails_form_test.rb`

**Interfaces:**
- Produces: `Components::RailsForm.new(action:, method: :post, **attrs)`. It renders `RubyUI::Form` with `method="post"` (or `"get"` when `method: :get`), a hidden `authenticity_token` input (value from `form_authenticity_token`, via `include Phlex::Rails::Helpers::FormAuthenticityToken`), and a hidden `_method` input when `method` is `:patch`, `:put` or `:delete`. Then it yields. Usage: `render Components::RailsForm.new(action: session_path) { ... }`. Every later form uses it.

- [ ] **Step 1:** Run `bin/rails g ruby_ui:component Form Input Table`, then `bin/rubocop -a`.
- [ ] **Step 2: Failing test** `test/components/rails_form_test.rb`. It is a unit test against the Phlex output:

```ruby
require "test_helper"

class RailsFormTest < ActionView::TestCase
  test "adds the CSRF token and a _method override for delete" do
    html = render(Components::RailsForm.new(action: "/session", method: :delete)) { "" }
    form = Nokogiri::HTML5.fragment(html).at_css("form[action='/session'][method=post]")
    assert form
    assert form.at_css("input[type=hidden][name=authenticity_token]")
    assert_equal "delete", form.at_css("input[type=hidden][name=_method]")["value"]
  end

  test "post forms have no _method input" do
    html = render(Components::RailsForm.new(action: "/session")) { "" }
    assert_nil Nokogiri::HTML5.fragment(html).at_css("input[name=_method]")
  end
end
```

If `render` of a Phlex component in `ActionView::TestCase` doesn't return HTML in this setup, switch to `view_context.render(...)` and keep the same assertions.

- [ ] **Step 3:** Run it and confirm it fails (`NameError: uninitialized constant Components::RailsForm`).
- [ ] **Step 4:** Implement `app/components/rails_form.rb` (`class Components::RailsForm < Components::Base`).
- [ ] **Step 5:** Run it and confirm it passes. Then run `bin/rubocop` and `bin/rails test test/components`.
- [ ] **Step 6: Commit:** `git add -A && git commit -m "Add RubyUI Form, Input and Table, and a Rails form wrapper"`

### Task 5: Sign-in page, signed-in layout, `/home` behind sign-in

**Files:**
- Create: `app/views/sessions/new.rb`, `app/components/layouts/app.rb`, `app/controllers/signed_in_controller.rb`, `test/controllers/sessions_controller_test.rb` (replace the generated one), `test/system/sign_in_test.rb`
- Modify: `app/controllers/concerns/authentication.rb` (`after_authentication_url`), `app/controllers/sessions_controller.rb`, `app/controllers/landing_controller.rb`, `app/controllers/home_controller.rb`, `app/components/layouts/public.rb`, `test/controllers/home_controller_test.rb`, `test/components/layouts_test.rb`, `test/application_system_test_case.rb`

**Interfaces:**
- Consumes: `Components::RailsForm` (Task 4), fixtures `users(:admin)`, `users(:member)`, and `sign_in_as(user)` (Task 3).
- Produces:
  - `SignedInController < ApplicationController` with `layout -> { Components::Layouts::App }`. Every signed-in controller inherits it (Home now, Admin in Task 10).
  - `Components::Layouts::App < Components::Layouts::Base`. Its header has the wordmark link to `home_path`, a `nav` (Task 10 adds the admin link here), `Current.user.email_address` in `text-muted-foreground`, and a sign-out `RailsForm(action: session_path, method: :delete)` with `Button(type: :submit, variant: :ghost) { "Sign out" }`. Then `flash_messages` and `main(&)`.
  - `Views::Sessions::New.new(email_address: nil)`.
  - System test helper in `ApplicationSystemTestCase`: `sign_in_through_form(email, password = "Foobarbaz!12")`. It visits `new_session_url`, fills in `Email address` and `Password`, and clicks `Sign in`.
  - `after_authentication_url` returns `session.delete(:return_to_after_authenticating) || home_url`.

- [ ] **Step 1: Failing integration tests.** Replace `test/controllers/sessions_controller_test.rb`:

```ruby
require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "sign-in page renders the RubyUI form" do
    get new_session_path
    assert_response :success
    assert_select "head title", "Sign in · Lantern"
    assert_select "form[action='#{session_path}'] input[type=email][name=email_address]"
    assert_select "form input[type=password][name=password]"
    assert_select "a[href='#{new_password_path}']", "Forgot password?"
  end

  test "signing in lands on /home" do
    post session_path, params: { email_address: "me@markstarkman.com", password: "Foobarbaz!12" }
    assert_redirected_to home_url
  end

  test "signing in returns to the page that asked for it" do
    get home_path
    assert_redirected_to new_session_path
    post session_path, params: { email_address: "me@markstarkman.com", password: "Foobarbaz!12" }
    assert_redirected_to home_url
  end

  test "a wrong password shows the generic alert" do
    post session_path, params: { email_address: "me@markstarkman.com", password: "wrong" }
    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "[data-flash=alert]", /Try another email address or password/
  end

  test "signed-in users skip the sign-in page" do
    sign_in_as users(:member)
    get new_session_path
    assert_redirected_to home_path
  end

  test "signing out ends the session" do
    sign_in_as users(:member)
    delete session_path
    assert_redirected_to new_session_path
    get home_path
    assert_redirected_to new_session_path
  end

  test "there is no sign-up route" do
    %w[/sign_up /signup /registrations /users/new /users].each do |path|
      assert_raises(ActionController::RoutingError, path) { Rails.application.routes.recognize_path(path, method: :get) }
    end
  end
end
```

Update `test/controllers/home_controller_test.rb`: "signed-out visitors are sent to sign in" (`get home_url` → `assert_redirected_to new_session_path`). "Home renders inside the app layout": `sign_in_as users(:member)`, then `assert_select "body > header", /member@markstarkman.com/`, `assert_select "body > header form[action='#{session_path}'] input[name=_method][value=delete]"` and `assert_select "body > main h1", "Welcome to Lantern"`. In `test/components/layouts_test.rb` add `assert_select "body > header nav a[href='#{new_session_path}']", "Sign in"` to the public test, and a new test that, when signed in, shows `a[href='#{home_path}']` "Open Lantern" on `/`.

- [ ] **Step 2:** Run `bin/rails test test/controllers test/components`. Expected: failures.
- [ ] **Step 3: Implement.**
  - `LandingController`: `allow_unauthenticated_access`.
  - `HomeController < SignedInController`. Update its comment to say it requires sign-in.
  - `SessionsController#new`: `return redirect_to home_path if authenticated?`, then `render Views::Sessions::New.new`. Leave `create`/`destroy` as generated.
  - `Authentication#after_authentication_url`: use `home_url`.
  - `Views::Sessions::New`: `content_for(:title, "Sign in · Lantern")`. A centered `Card(class: "mx-auto mt-16 max-w-sm")` with `CardHeader { CardTitle { "Sign in" } }` and `CardContent` holding a `RailsForm(action: session_path, class: "space-y-6")` with two `FormField`s. Email: `FormFieldLabel(for: "email_address") { "Email address" }`, `Input(type: :email, id: "email_address", name: "email_address", required: true, autofocus: true, autocomplete: "username", value: @email_address)`, `FormFieldError()`. Password: same shape with `type: :password`, `autocomplete: "current-password"`, label `Password`. Then `Button(type: :submit, class: "w-full") { "Sign in" }`. A `CardFooter` holds `Link(href: new_password_path) { "Forgot password?" }`.
  - `Components::Layouts::Public`: add `extend Phlex::Rails::HelperMacros` (if not already available) and `register_value_helper :authenticated?`. In `nav`, after "How it works", add `Link(href: home_path, variant: :primary) { "Open Lantern" }` if `authenticated?`, else `Link(href: new_session_path, variant: :primary) { "Sign in" }`. Check `link.rb` for the variant names that exist.
  - `Components::Layouts::App` and `SignedInController` as in Interfaces.
- [ ] **Step 4:** Run `bin/rails test`. Expected: all pass, except the generated `passwords_controller_test.rb`, which Task 6 rewrites. If it fails, leave it.
- [ ] **Step 5: System test** `test/system/sign_in_test.rb`, plus `sign_in_through_form` in `test/application_system_test_case.rb`:

```ruby
test "sign in, land on home, sign out" do
  sign_in_through_form "member@markstarkman.com"
  assert_current_path home_path
  assert_text "Welcome to Lantern"
  click_on "Sign out"
  assert_current_path new_session_path
end
```

Run: `bin/rails test:system test/system/sign_in_test.rb`. Expected: pass.
- [ ] **Step 6: Commit:** `bin/rubocop` clean, then `git add -A && git commit -m "Sign in with RubyUI pages; /home requires sign-in"`.

### Task 6: Password reset pages in RubyUI

**Files:**
- Create: `app/views/passwords/new.rb`, `app/views/passwords/edit.rb`, `test/controllers/passwords_controller_test.rb` (replace the generated one)
- Modify: `app/controllers/passwords_controller.rb`

**Interfaces:**
- Consumes: `Components::RailsForm`, `User#change_password` (Task 3).
- Produces: `Views::Passwords::New.new`, and `Views::Passwords::Edit.new(token:, user:)`, which shows `user.errors.where(:password)` / `(:password_confirmation)` in `FormFieldError(errors: ...)`. Task 11 reuses the edit view's field layout for invitations. Keep the password field markup in a private method `password_fields(user)` in a small module `Components::PasswordFields` (`app/components/password_fields.rb`), so Task 11 can `include` it.

- [ ] **Step 1: Failing tests.** Replace `test/controllers/passwords_controller_test.rb`. Keep the generated tests for new / create / unknown user / edit / invalid token, with `@user = users(:member)`. Replace the two update tests with:

```ruby
test "update with a valid password resets it and signs out everywhere" do
  sign_in_as @user
  assert_changes -> { @user.reload.password_digest } do
    put password_path(@user.password_reset_token), params: { password: "Newpassword!34", password_confirmation: "Newpassword!34" }
  end
  assert_redirected_to new_session_path
  assert_empty @user.sessions.reload
end

test "update that breaks a rule re-renders with the rule's message" do
  token = @user.password_reset_token
  assert_no_changes -> { @user.reload.password_digest } do
    put password_path(token), params: { password: "short", password_confirmation: "short" }
  end
  assert_response :unprocessable_content
  assert_select "[data-slot=field-error]", /must be at least 12 characters/
end

test "update with a blank password changes nothing" do
  token = @user.password_reset_token
  assert_no_changes -> { @user.reload.password_digest } do
    put password_path(token), params: { password: "", password_confirmation: "" }
  end
  assert_response :unprocessable_content
  assert_select "[data-slot=field-error]", /can't be blank/
end

test "update with non-matching passwords re-renders" do
  put password_path(@user.password_reset_token), params: { password: "Foobarbaz!12", password_confirmation: "Foobarbaz!13" }
  assert_response :unprocessable_content
  assert_select "[data-slot=field-error]", /doesn't match/
end
```

- [ ] **Step 2:** Run it and confirm the new tests fail.
- [ ] **Step 3: Implement.**
  - `new` renders `Views::Passwords::New.new`: a card titled "Reset your password" with an email field and a "Send reset link" button posting to `passwords_path`.
  - `edit` renders `Views::Passwords::Edit.new(token: params[:token], user: @user)`: a card titled "Choose a new password", a `RailsForm(action: password_path(token), method: :put)`, `password_fields(user)` (two `FormField`s: `New password` / `password`, `Confirm password` / `password_confirmation`, with `autocomplete: "new-password"` and `minlength: 12`), and a `FormFieldHint` on the first field: "At least 12 characters, with an uppercase letter, a lowercase letter, a special character and 2 digits."
  - `update` calls `@user.change_password(password: params[:password], password_confirmation: params[:password_confirmation])`. On success it destroys sessions and redirects as generated. On failure it renders `Views::Passwords::Edit.new(token: params[:token], user: @user), status: :unprocessable_content`.
- [ ] **Step 4:** Run `bin/rails test`. Expected: all pass.
- [ ] **Step 5: Commit:** `git add -A && git commit -m "Password reset pages in RubyUI, with password rule errors"`

### Task 7: Development seeds, docs, PR 2

**Files:**
- Modify: `db/seeds.rb`, `README.md`, `CLAUDE.md`, `app/components/CLAUDE.md`, `test/CLAUDE.md`
- Create: `test/db/seeds_test.rb`

**Interfaces:**
- Produces: in development, `db/seeds.rb` creates `me@markstarkman.com` and `member@markstarkman.com` with `Foobarbaz!12`, idempotently (`User.find_or_create_by!(email_address:) { |u| u.password = u.password_confirmation = "Foobarbaz!12" }`). Task 8 adds `admin: true` for `me@`.

- [ ] **Step 1: Failing test** `test/db/seeds_test.rb`:

```ruby
require "test_helper"

class SeedsTest < ActiveSupport::TestCase
  test "seeds create no users outside development" do
    assert_no_difference("User.count") { load Rails.root.join("db/seeds.rb") }
  end
end
```

This passes trivially today. It guards the `return unless Rails.env.development?` line. Write it, run it, and confirm it passes before and after the change.

- [ ] **Step 2: Implement** `db/seeds.rb`: replace the boilerplate with a comment on why (known passwords must never reach production), `return unless Rails.env.development?`, then the two users.
- [ ] **Step 3: Verify:** `bin/rails db:seed && bin/rails runner 'puts User.pluck(:email_address).sort'`. Expected: `me@markstarkman.com` and `member@markstarkman.com`. Run it twice. The second run must not raise.
- [ ] **Step 4: Docs.**
  - Root `CLAUDE.md` "Project state": models `User`, `Session`, `Current`. Routes `/session`, `/passwords`. `/home` requires sign-in. Add a short "Authentication" paragraph: every controller requires sign-in (`Authentication` concern in `ApplicationController`) unless it calls `allow_unauthenticated_access`. Signed-in controllers inherit `SignedInController` (App layout). No sign-up exists, and none should be added.
  - `app/components/CLAUDE.md`: document `layouts/app.rb`, `SignedInController`, `Components::RailsForm` (use it for every form, never a bare `form`), and `Components::PasswordFields`.
  - `test/CLAUDE.md`: fixtures `users(:admin)` / `users(:member)`, password `Foobarbaz!12`, `sign_in_as(user)` / `sign_out` for integration tests (`test/test_helpers/session_test_helper.rb`), and `sign_in_through_form(email)` for system tests.
  - `README.md`: replace "There is no sign-in yet…" with a short description of sign-in. Add "Seed logins (development): `me@markstarkman.com` / `member@markstarkman.com`, password `Foobarbaz!12` (`bin/rails db:seed`)."
- [ ] **Step 5: All checks:** `bin/rubocop`, `bin/rails test`, `bin/rails test:system`, `bin/brakeman --no-pager`, `bin/bundler-audit`. Expected: all clean.
- [ ] **Step 6: Screenshots** (see "PR screenshots"), into `tmp/pr-screenshots/auth-2-sign-in/`:
  1. `01-landing-signed-out.png`: `/`, header shows "Sign in".
  2. `02-sign-in.png`: `/session/new`.
  3. `03-sign-in-error.png`: after submitting a wrong password (the alert shows).
  4. `04-forgot-password.png`: `/passwords/new`.
  5. `05-reset-password-errors.png`: `/passwords/<token>/edit` after submitting `short`/`short`, with the token from `users(:member).password_reset_token`.
  6. `06-home-signed-in.png`: `/home` after `sign_in_through_form "member@markstarkman.com"`.
  7. `07-landing-signed-in.png`: `/` while signed in, header shows "Open Lantern".

  Open each PNG with the Read tool and check that it shows what its name says. Fix the script (or the UI) if not. Upload them to `pr-screenshots/auth-2-sign-in/`.
- [ ] **Step 7: Commit, push, PR.** `git add -A && git commit -m "Development seed users and auth docs"`, then `git push -u origin auth-2-sign-in`, then `gh pr create --base auth-1-mailpit --title "Sign in with the Rails generator and RubyUI pages"`. The body starts with `> **Stacked on #<PR1>.** Review and merge #<PR1> first.` Include the `## Screenshots` section. Assumptions to list: screenshots hosted on the unmerged `pr-screenshots` branch; bcrypt added by the generator; `SignedInController` base; `RailsForm` wrapper; email format validation; password rules and copy; seeds dev-only; `/home` now requires sign-in; signed-in users visiting `/session/new` go to `/home`. Record `<PR2>`.

---

## PR 3: Admin flag and invitations (branch `auth-3-invitations`, base `auth-2-sign-in`)

### Task 8: Admin flag, invitation state and token on `User`

**Files:**
- Create: `db/migrate/*_add_admin_and_invitations_to_users.rb`
- Modify: `app/models/user.rb`, `test/models/user_test.rb`, `test/fixtures/users.yml`, `db/seeds.rb`

**Interfaces:**
- Consumes: `User#change_password` (Task 3).
- Produces:
  - Columns: `admin` boolean `null: false, default: false`. `invitation_sent_at` datetime. `invitation_accepted_at` datetime.
  - Scopes `User.invited` (`where.not(invitation_sent_at: nil).where(invitation_accepted_at: nil)`) and `User.active` (`where(invitation_sent_at: nil).or(where.not(invitation_accepted_at: nil))`). Predicate `User#invited? -> Boolean`.
  - `generates_token_for :invitation, expires_in: 7.days { [invitation_sent_at&.iso8601(6), password_salt&.last(10)] }`.
  - `User.placeholder_password -> String`: `"#{SecureRandom.base58(24)}Aa!12"` (meets every rule).
  - `User.invite(email_address) -> User`. It normalizes the email, then: no user → creates one with the placeholder password and calls `send_invitation!`. Invited user → calls `send_invitation!` on it. Active user → returns `User.new(email_address:)` with `errors.add(:email_address, "already has an account")`. Invalid email → returns the unsaved user with its validation errors. The caller checks `user.errors.empty?`.
  - `User#send_invitation! -> void`: `update!(invitation_sent_at: Time.current)`, then `InvitationsMailer.invite(self).deliver_later`.
  - **Order:** `User.invite` and `send_invitation!` need the mailer, so they are built in **Task 9**. This task builds everything else in this list. Its tests are the ones below marked *(Task 8)*. The ones marked *(Task 9)* go into `user_test.rb` in Task 9.
  - `User#accept_invitation(password:, password_confirmation:) -> Boolean`: assigns `invitation_accepted_at = Time.current`, then returns `change_password(...)`. On failure, `invitation_accepted_at` is restored to nil (`restore_attributes([:invitation_accepted_at])`).
  - Fixture `users(:invitee)`: `invitee@example.com`, `invitation_sent_at: <%= 1.day.ago %>`, digest of the placeholder password. Fixture `users(:admin)` gets `admin: true`.

- [ ] **Step 1:** `git switch -c auth-3-invitations auth-2-sign-in`
- [ ] **Step 2:** `bin/rails g migration AddAdminAndInvitationsToUsers admin:boolean invitation_sent_at:datetime invitation_accepted_at:datetime`. Edit the generated migration to `null: false, default: false` on `admin`. Run `bin/rails db:migrate`.
- [ ] **Step 3: Failing tests** (add to `test/models/user_test.rb`):

```ruby
include ActiveJob::TestHelper

# (Task 8)
test "admin defaults to false" do
  assert_not User.new.admin?
end

# (Task 9)
test "invite creates an invited user and sends the email" do
  user = nil
  assert_enqueued_emails(1) { user = User.invite(" New@Example.com ") }
  assert user.persisted?
  assert_equal "new@example.com", user.email_address
  assert user.invited?
  assert_not user.admin?
end

# (Task 9)
test "inviting an invited address resends instead of duplicating" do
  assert_no_difference("User.count") { User.invite("INVITEE@example.com ") }
  assert_enqueued_emails 1
end

# (Task 9)
test "inviting an active user returns an error and sends nothing" do
  user = User.invite("member@markstarkman.com")
  assert_includes user.errors.full_messages, "Email address already has an account"
  assert_enqueued_emails 0
end

# (Task 9)
test "inviting an invalid address returns validation errors" do
  assert_not_empty User.invite("nope").errors[:email_address]
end

# (Task 9)
test "invitation token stops working after a resend, even in the same second" do
  invitee = users(:invitee)
  freeze_time do
    token = invitee.generate_token_for(:invitation)
    invitee.send_invitation!
    assert_nil User.find_by_token_for(:invitation, token)
  end
end

# (Task 8)
test "invitation token expires after 7 days" do
  token = users(:invitee).generate_token_for(:invitation)
  travel 7.days + 1.minute
  assert_nil User.find_by_token_for(:invitation, token)
end

# (Task 8)
test "accepting sets the password and is single-use" do
  invitee = users(:invitee)
  token = invitee.generate_token_for(:invitation)
  assert invitee.accept_invitation(password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12")
  assert_not invitee.reload.invited?
  assert_nil User.find_by_token_for(:invitation, token)
end

# (Task 8)
test "accepting with a blank password fails and stays invited" do
  invitee = users(:invitee)
  assert_not invitee.accept_invitation(password: "", password_confirmation: "")
  assert invitee.reload.invited?
end

# (Task 8)
test "active and invited scopes" do
  assert_includes User.invited, users(:invitee)
  assert_includes User.active, users(:member)
  assert_not_includes User.active, users(:invitee)
end
```

- [ ] **Step 4:** Run `bin/rails test test/models/user_test.rb`. Expected: failures.
- [ ] **Step 5:** Implement the Task 8 items in Interfaces in `app/models/user.rb`. Update fixtures. In `db/seeds.rb` set `admin: true` on `me@markstarkman.com` (`find_or_create_by!` block, then `update!(admin: true)` so re-seeding an existing DB also sets it).
- [ ] **Step 6:** Run the *(Task 8)* model tests and confirm they pass. Then `bin/rails test` and `bin/rubocop`.
- [ ] **Step 7: Commit:** `git add -A && git commit -m "Admin flag and invitation state on User"`

### Task 9: Invitation email

**Files:**
- Create: `app/mailers/invitations_mailer.rb`, `app/views/invitations_mailer/invite.html.erb`, `app/views/invitations_mailer/invite.text.erb`, `test/mailers/invitations_mailer_test.rb`, `test/mailers/previews/invitations_mailer_preview.rb`
- Modify: `app/mailers/application_mailer.rb` (`default from: "Lantern <no-reply@markstarkman.com>"`)

**Interfaces:**
- Consumes: `User#generate_token_for(:invitation)` (Task 8). The route helper `edit_invitation_url(token)` comes from Task 11. Add the route `resources :invitations, param: :token, only: %i[edit update]` **now** in `config/routes.rb` so the mailer can build URLs.
- Produces: `User.invite` and `User#send_invitation!` exactly as specified in Task 8's Interfaces, and `InvitationsMailer.invite(user) -> Mail::Message`, with subject `You're invited to Lantern`, `to: user.email_address`, and a body with the link `edit_invitation_url(user.generate_token_for(:invitation))` and the sentence "This link expires in 7 days."

- [ ] **Step 1: Failing test:**

```ruby
require "test_helper"

class InvitationsMailerTest < ActionMailer::TestCase
  test "invite links to the set-password page" do
    user = users(:invitee)
    mail = InvitationsMailer.invite(user)
    assert_equal "You're invited to Lantern", mail.subject
    assert_equal [ "invitee@example.com" ], mail.to
    assert_equal [ "no-reply@markstarkman.com" ], mail.from
    token = mail.text_part.body.to_s[%r{/invitations/([^/\s]+)/edit}, 1]
    assert_equal user, User.find_by_token_for(:invitation, token)
    assert_match "expires in 7 days", mail.html_part.body.to_s
  end
end
```

Also add the five *(Task 9)* tests from Task 8 Step 3 to `test/models/user_test.rb`.

- [ ] **Step 2:** Run the mailer test and the *(Task 9)* tests, and confirm they fail. **Step 3:** Implement the mailer, templates, route, preview (`InvitationsMailer.invite(User.invited.first || User.first)`), `User.invite` and `User#send_invitation!`. **Step 4:** Run it and confirm it passes. **Step 5:** `bin/rubocop`, then `git add -A && git commit -m "Invite users by email"`.

### Task 10: Admin invitations page

**Files:**
- Create: `app/controllers/admin/base_controller.rb`, `app/controllers/admin/invitations_controller.rb`, `app/views/admin/invitations/index.rb`, `test/controllers/admin/invitations_controller_test.rb`
- Modify: `config/routes.rb`, `app/components/layouts/app.rb`, `test/controllers/home_controller_test.rb`

**Interfaces:**
- Consumes: `SignedInController`, `Components::RailsForm`, `User.invite`, `User#send_invitation!`, `User#invited?`, `User.order`.
- Produces:
  - Routes `admin_invitations_path` (GET index, POST create) and `resend_admin_invitation_path(user)` (POST).
  - `Admin::BaseController < SignedInController` with `before_action :require_admin`, which does `head :not_found unless Current.user.admin?`.
  - `Views::Admin::Invitations::Index.new(users:, invite: User.new)`. The invite form posts `email_address`, and `FormFieldError(errors: invite.errors.where(:email_address))`. The table has columns Email, Status (`Badge`: "Admin" if `admin?`, else "Invited" if `invited?`, else "Active"), Invited (`invitation_sent_at&.to_fs(:long)`), and an actions column with a `RailsForm(action: resend_admin_invitation_path(user))` + `Button(type: :submit, variant: :outline, size: :sm) { "Resend" }` on invited rows. Title: `Invite people · Lantern`. Heading: `Invite people`.
  - App layout `nav` shows `Link(href: admin_invitations_path) { "Invite people" }` only when `Current.user.admin?`.

- [ ] **Step 1: Failing tests:**

```ruby
require "test_helper"

class Admin::InvitationsControllerTest < ActionDispatch::IntegrationTest
  test "signed-out visitors are sent to sign in" do
    get admin_invitations_path
    assert_redirected_to new_session_path
  end

  test "non-admins get 404 for every action and nothing is created" do
    sign_in_as users(:member)
    get admin_invitations_path
    assert_response :not_found
    assert_no_difference("User.count") { post admin_invitations_path, params: { email_address: "x@example.com" } }
    assert_response :not_found
    post resend_admin_invitation_path(users(:invitee))
    assert_response :not_found
    assert_enqueued_emails 0
  end

  test "admins see every user with their status" do
    sign_in_as users(:admin)
    get admin_invitations_path
    assert_response :success
    assert_select "head title", "Invite people · Lantern"
    assert_select "td", "invitee@example.com"
    assert_select "td", "Invited"
    assert_select "form[action='#{resend_admin_invitation_path(users(:invitee))}']"
    assert_select "form[action='#{resend_admin_invitation_path(users(:member))}']", 0
  end

  test "inviting a new address sends the email" do
    sign_in_as users(:admin)
    assert_difference("User.count") { post admin_invitations_path, params: { email_address: "new@example.com" } }
    assert_redirected_to admin_invitations_path
    assert_enqueued_emails 1
    follow_redirect!
    assert_select "[data-flash=notice]", "Invitation sent to new@example.com"
  end

  test "inviting an active user re-renders with an error" do
    sign_in_as users(:admin)
    post admin_invitations_path, params: { email_address: "member@markstarkman.com" }
    assert_response :unprocessable_content
    assert_select "[data-slot=field-error]", /already has an account/
  end

  test "resend sends a fresh link" do
    sign_in_as users(:admin)
    post resend_admin_invitation_path(users(:invitee))
    assert_redirected_to admin_invitations_path
    assert_enqueued_emails 1
  end

  test "resend for an active user redirects with an alert" do
    sign_in_as users(:admin)
    post resend_admin_invitation_path(users(:member))
    assert_redirected_to admin_invitations_path
    follow_redirect!
    assert_select "[data-flash=alert]", /already accepted/
  end
end
```

Add to `home_controller_test.rb`: admins see `a[href='#{admin_invitations_path}']` "Invite people" in the header. Members don't (`assert_select ..., 0`).
- [ ] **Step 2:** Run it and confirm it fails. **Step 3:** Implement. `create` does `user = User.invite(params[:email_address].to_s)`. If `user.errors.empty?` it redirects with `notice: "Invitation sent to #{user.email_address}"`. Otherwise it renders the index with `invite: user` and status 422. `resend`: `user = User.find(params[:id])`. If invited, it calls `send_invitation!` and redirects with the same notice. Otherwise it redirects with `alert: "#{user.email_address} has already accepted their invitation."`. **Step 4:** Run `bin/rails test` and confirm it passes. **Step 5:** `bin/rubocop`, then `git add -A && git commit -m "Admin page to invite people and resend invitations"`.

### Task 11: Accepting an invitation; invited users can't reset

**Files:**
- Create: `app/controllers/invitations_controller.rb`, `app/views/invitations/edit.rb`, `test/controllers/invitations_controller_test.rb`
- Modify: `app/controllers/passwords_controller.rb`, `test/controllers/passwords_controller_test.rb`, `test/controllers/sessions_controller_test.rb`

**Interfaces:**
- Consumes: `User.find_by_token_for(:invitation, token)`, `User#invited?`, `User#accept_invitation`, `Components::PasswordFields`, `start_new_session_for` (generator).
- Produces: `Views::Invitations::Edit.new(token:, user:)`, with title `Set your password · Lantern`, a card titled `Set your password`, the line `Signing in as <email>` in muted text, `password_fields(user)`, and the button `Set password and sign in`.

- [ ] **Step 1: Failing tests:**

```ruby
require "test_helper"

class InvitationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @invitee = users(:invitee)
    @token = @invitee.generate_token_for(:invitation)
  end

  test "the link shows the set-password page" do
    get edit_invitation_path(@token)
    assert_response :success
    assert_select "head title", "Set your password · Lantern"
    assert_select "main", /Signing in as invitee@example.com/
  end

  test "setting a valid password signs in and lands on home" do
    patch invitation_path(@token), params: { password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12" }
    assert_redirected_to home_path
    assert_not @invitee.reload.invited?
    follow_redirect!
    assert_response :success
  end

  test "an invalid password re-renders with errors and keeps the invite" do
    patch invitation_path(@token), params: { password: "short", password_confirmation: "short" }
    assert_response :unprocessable_content
    assert @invitee.reload.invited?
  end

  test "a blank password re-renders and keeps the invite" do
    patch invitation_path(@token), params: { password: "", password_confirmation: "" }
    assert_response :unprocessable_content
    assert @invitee.reload.invited?
  end

  test "used, expired and bogus links redirect to sign in" do
    expired = @token
    travel 8.days
    get edit_invitation_path(expired)
    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "[data-flash=alert]", /expired or was already used/

    get edit_invitation_path("bogus")
    assert_redirected_to new_session_path
  end

  test "a token for an active user is rejected" do
    token = users(:member).generate_token_for(:invitation)
    get edit_invitation_path(token)
    assert_redirected_to new_session_path
  end
end
```

Add to `passwords_controller_test.rb`: "invited users get no reset email". POST `passwords_path` with `invitee@example.com`, then `assert_enqueued_emails 0` and the same notice as for unknown users. Add to `sessions_controller_test.rb`: "invited users can't sign in". POST `session_path` with the invitee's email and any password, then `assert_redirected_to new_session_path`.

- [ ] **Step 2:** Run it and confirm it fails. **Step 3:** Implement. `InvitationsController < ApplicationController` has `allow_unauthenticated_access` and `before_action :set_user_by_token`. That method sets `@user = User.find_by_token_for(:invitation, params[:token])`, and if `@user.nil? || !@user.invited?` redirects to `new_session_path` with `alert: "That invitation link has expired or was already used. Ask for a new one."`. `update`: on `@user.accept_invitation(password: params[:password], password_confirmation: params[:password_confirmation])`, it calls `start_new_session_for(@user)` and `redirect_to home_path`. Otherwise it renders the edit view with 422. In `PasswordsController#create`, change the lookup to `User.active.find_by(email_address: params[:email_address])`. **Step 4:** Run `bin/rails test` and confirm it passes. **Step 5:** `bin/rubocop`, then `git add -A && git commit -m "Accept an invitation by setting a password"`.

### Task 12: End-to-end system test, docs, PR 3

**Files:**
- Create: `test/system/invitations_test.rb`
- Modify: `README.md`, `CLAUDE.md`, `test/CLAUDE.md`

- [ ] **Step 1: System test:**

```ruby
require "application_system_test_case"

class InvitationsTest < ApplicationSystemTestCase
  include ActiveJob::TestHelper

  test "an admin invites someone who sets a password and lands on home" do
    sign_in_through_form "me@markstarkman.com"
    click_on "Invite people"
    fill_in "Email address", with: "friend@example.com"
    perform_enqueued_jobs { click_on "Send invitation" }
    assert_text "Invitation sent to friend@example.com"
    click_on "Sign out"

    link = ActionMailer::Base.deliveries.last.text_part.body.to_s[%r{http\S+/invitations/\S+/edit}]
    visit URI(link).request_uri
    fill_in "New password", with: "Friendpass!34"
    fill_in "Confirm password", with: "Friendpass!34"
    click_on "Set password and sign in"
    assert_current_path home_path
    assert_text "friend@example.com"
  end
end
```

The invite form's submit button reads `Send invitation`. If `perform_enqueued_jobs` around a Capybara click doesn't capture the job (the server runs in another thread), set `ActiveJob::Base.queue_adapter = :inline` in this test's `setup` and restore it in `teardown`.
- [ ] **Step 2:** Run `bin/rails test:system` and confirm it passes.
- [ ] **Step 3: Docs.**
  - `README.md`: an "Accounts and invitations" section. There's no sign-up. To make an admin: `bin/rails runner 'User.find_by!(email_address: "you@example.com").update!(admin: true)'`. Admins invite at `/admin/invitations`. Links last 7 days, and a resend replaces the old link. Read the emails in Mailpit locally. Production email delivery isn't set up yet.
  - Root `CLAUDE.md` project state: invitation routes and the admin namespace. `admin` is console-only and must never be permitted in params.
  - `test/CLAUDE.md`: the `users(:invitee)` fixture.
- [ ] **Step 4: All checks:** `bin/rubocop`, `bin/rails test`, `bin/rails test:system`, `bin/brakeman --no-pager`, `bin/bundler-audit`. Expected: all clean.
- [ ] **Step 5: Screenshots** into `tmp/pr-screenshots/auth-3-invitations/`. Same process as Task 7 Step 6. For the email screenshot, build the HTML with `InvitationsMailer.invite(users(:invitee)).html_part.body.to_s`, visit any app page, then replace the page with it: `page.execute_script("document.open(); document.write(arguments[0]); document.close();", html)`. Screenshot after that.
  1. `01-home-admin.png`: `/home` signed in as `me@markstarkman.com`, header shows "Invite people".
  2. `02-admin-invitations.png`: `/admin/invitations` with the member, admin and invitee rows.
  3. `03-admin-invite-error.png`: after inviting `member@markstarkman.com` (the "already has an account" error).
  4. `04-admin-invite-sent.png`: after inviting `friend@example.com` (notice, new Invited row).
  5. `05-invitation-email.png`: the HTML invitation email.
  6. `06-set-password.png`: `/invitations/<token>/edit` for `users(:invitee)`.
  7. `07-set-password-errors.png`: the same page after submitting `short`/`short`.
  8. `08-invite-link-expired.png`: the sign-in page with the expired-link alert (visit `/invitations/bogus/edit`).

  Check each PNG with the Read tool, then upload them to `pr-screenshots/auth-3-invitations/`.
- [ ] **Step 6: Commit, push, PR.** `git add -A && git commit -m "Invitation system test and docs"`, then `git push -u origin auth-3-invitations`, then `gh pr create --base auth-2-sign-in --title "Admins invite people by email"`. The body starts with `> **Stacked on #<PR2>.** Review and merge #<PR2> first.` Include the `## Screenshots` section. Assumptions to list: invite state on `User` (approach A), `User.invite` returning a user with errors instead of raising, 404 for non-admins, invited users can't reset, the token embeds microsecond `invitation_sent_at`, and production mail is still a gap.
- [ ] **Step 7:** Give the user all three PR URLs in merge order: PR1, PR2, PR3.
