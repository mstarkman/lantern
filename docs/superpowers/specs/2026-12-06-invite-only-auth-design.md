# Invite-only authentication

Status: approved in conversation 2026-12-06; revised to match execution rulings (see the plan's "Execution rulings")

## Intent

Lantern is a personal budgeting tool, and it should only let in people Mark has chosen. There is no public sign-up. An admin invites someone by email. That person follows the link, sets a password, and from then on signs in with email and password. Who owns which budget, and whether invited people share one, is **not decided yet**. Authentication must not assume either answer.

This doc also records how auth was designed, for future reference.

## Goals

1. Email and password sign-in, built on `bin/rails generate authentication` (Rails 8.1).
2. Every auth page is a Phlex view built from RubyUI components. No ERB page views.
3. No sign-up page, route, controller action or link.
4. A user can be an admin. The flag changes only from the Rails console.
5. Admins invite new users by email. The invitee clicks the link, sets a password, and is signed in.
6. Development seed users use `@markstarkman.com` emails.
7. `bin/dev` always starts Mailpit, and development mail goes to it.
8. After signing in (or accepting an invite), the user lands on `/home`.

## Non-goals

- Production email delivery (SMTP or provider settings). Invites and password resets only send locally until this is set up separately.
- Removing, deactivating or editing users. Changing roles in the UI.
- Budget ownership or sharing.
- Social login, 2FA, magic links.

## Anti-goals (a failure even if it works)

- Any path that lets someone create an account without an admin's invite.
- A screen, param or API that can set `admin`.
- Known-password seed users existing in production.
- Revealing whether an email address has an account (on sign-in failure or password reset).
- Hand-written markup where a RubyUI component exists.

## Constraints

- Rails 8.1, Ruby 4.0.10, PostgreSQL. Minitest and fixtures only (`test/CLAUDE.md`).
- Views: Phlex classes in `app/views/<controller>/<action>.rb`, layouts in `app/components/layouts/` (`app/components/CLAUDE.md`). Mailer templates stay ERB under the existing `layouts/mailer.*.erb`. That is the documented exception.
- New gem: `bcrypt` (the generator uncomments it in the `Gemfile`). It is needed by `has_secure_password` and is approved, since the generator was requested.
- New dev tool: Mailpit, a Homebrew binary, not a gem. It is development-only and not needed in CI or production.
- Branch → PR workflow, as a stack of small PRs (see "Delivery").

## Approaches considered

|                | Approach                                                                                                                                                                                                                                     | Trade-off                                                                                                                                                                          |
| -------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **A (chosen)** | The invite lives on `User`. Inviting creates a user with a random unknown password and `invitation_sent_at`. The link carries a signed `generates_token_for :invitation` token (7 days), tied to `invitation_sent_at` and the password salt. | One table, no stored tokens, and it works the same way as the generator's password reset. Least code. No invite audit trail (who invited whom). It can be added later as a column. |
| B              | A separate `Invitation` model (email, token digest, inviter, expiry, accepted_at). The `User` is created on acceptance.                                                                                                                      | Full audit trail and a clean users table. About twice the code, plus a stored-token lifecycle.                                                                                     |
| C              | Reuse password reset as the invite.                                                                                                                                                                                                          | Almost no code, but a 15-minute link, "reset" wording, and no invited state. Fixing those turns it into A.                                                                         |

Mark picked **A**.

## Design

### Data

`users` (generator, plus additions):

| column                   | type                               | notes                                   |
| ------------------------ | ---------------------------------- | --------------------------------------- |
| `email_address`          | string, not null, unique           | normalized `strip.downcase` (generator) |
| `password_digest`        | string, not null                   | generator                               |
| `admin`                  | boolean, not null, default `false` | console only                            |
| `invitation_sent_at`     | datetime, null                     | set on invite and on resend             |
| `invitation_accepted_at` | datetime, null                     | set when the invitee sets a password    |

`sessions`: as generated (`user`, `ip_address`, `user_agent`).

**User states.** _Invited_ = `invitation_sent_at` present and `invitation_accepted_at` nil. _Active_ = everyone else. Users created in the console or seeds without an invite are active. Scopes: `User.invited`, `User.active`.

**Admin.** `admin` is never in any `params.permit` list. To make someone an admin: `bin/rails runner 'User.find_by!(email_address: "x@y").update!(admin: true)'` or the same call in `bin/rails console`. Documented in README.

### Invite token

```ruby
generates_token_for :invitation, expires_in: 7.days do
  [ invitation_sent_at&.iso8601(6), password_salt&.last(10) ]
end
```

- Resend updates `invitation_sent_at`, so earlier links stop working. It's embedded to the microsecond, so two resends within the same second still invalidate the earlier link.
- Accepting changes the password (and salt), so the link is single-use.
- `User.find_by_token_for(:invitation, token)` returns nil for expired, tampered, used or superseded tokens. The accept controller also checks that the user is still _invited_.

### Sign-in (generator, restyled)

- `GET/POST/DELETE /session` → `SessionsController` (generated): `new`, `create`, `destroy`, rate limit as generated.
- `after_authentication_url` returns `session.delete(:return_to_after_authenticating) || home_url`.
- **Invited users cannot sign in.** `SessionsController#create` authenticates only active users (`User.active.authenticate_by`), so a pending invitee is rejected even with the right password. Their placeholder password is also random and unknown. They get the same generic "Try another email address or password." alert. (Execution ruling: the design first relied on the unknown password alone; a test with the fixture's known placeholder showed nothing else enforced it.)
- Sign-out: a `Button` inside a `Components::RailsForm` with `method: :delete` (`DELETE /session`), in the signed-in layout's header. It redirects to `new_session_path`.

### Password reset (generator, restyled)

- `/passwords/new`, `/passwords/:token/edit` as generated, and the reset email as generated (ERB mailer views).
- **Invited users don't get a reset email.** The page still shows the same "check your email" notice, so nothing leaks. They need the admin to resend the invite. (Mark's decision.)

### Inviting (admin)

Routes:

```ruby
namespace :admin do
  resources :invitations, only: %i[index create] do
    resource :resend, only: :create, module: :invitations
  end
end
```

- `Admin::BaseController < SignedInController` has a `before_action` that responds `404` (`head :not_found`) unless `Current.user.admin?`. Signed-out visitors are sent to sign-in first (the normal `require_authentication`).
- `GET /admin/invitations` (`Views::Admin::Invitations::Index`): an invite form (`Form`, `FormField`, `Input(type: :email)`, `Button`), and a `Table` of all users: email, `Badge` _Admin_ / _Invited_ / _Active_, invited-at, and a _Resend_ button on invited rows.
- `POST /admin/invitations` with `email_address`:
  - New email: create the user with `password: User.placeholder_password` (`"#{SecureRandom.base58(24)}Aa!12"`, which meets the password rules), set `invitation_sent_at: Time.current`, send `InvitationsMailer.invite(user).deliver_later`, then redirect with notice "Invitation sent to x".
  - Already invited: treat it as a resend (new link, same notice).
  - Already active: re-render with the error "x already has an account." (Only admins see this page, so naming the account is fine here.)
  - Invalid email: re-render with a validation error, status `422`.
- `POST /admin/invitations/:invitation_id/resend` (`Admin::Invitations::ResendsController#create`; resending is its own resource, not a custom action, per the RESTful-routes rule in `app/controllers/CLAUDE.md`): only for invited users (otherwise redirect with an alert). It updates `invitation_sent_at` and re-sends.
- Logic lives on the model, and controllers stay thin:
  - `User.invite(email_address) -> User` creates and emails a new invitee, resends to an existing invitee, and otherwise returns an unsaved user carrying errors ("already has an account", or validation errors). It doesn't raise; callers check `user.errors.empty?`.
  - `User#send_invitation!` sets `invitation_sent_at` and emails the link (used for invite and resend).
  - `User#accept_invitation(password:, password_confirmation:) -> Boolean` sets the password and `invitation_accepted_at`; a blank password fails.

### Accepting an invite

Routes: `resources :invitations, param: :token, only: %i[edit update]` (public, `allow_unauthenticated_access`).

- `GET /invitations/:token/edit` (`Views::Invitations::Edit`): a card titled "Set your password", which shows the email (read-only text) and `password` + `password_confirmation` inputs.
- Invalid, expired or used token: redirect to `new_session_path` with the alert "That invitation link has expired or was already used. Ask for a new one."
- `PATCH /invitations/:token`: `accept_invitation` sets the password and `invitation_accepted_at`. Then `start_new_session_for(user)` and redirect to `home_path`. If validation fails (mismatch or blank), re-render with errors, status `422`.
- If someone is already signed in when they open an invite link, they get no special handling. Accepting signs in as the invitee, replacing the current session. (Builder's call.)

### Invitation email

`InvitationsMailer#invite(user)`, with ERB HTML and text templates in `app/views/invitations_mailer/`. Subject: "You're invited to Lantern". The body says who it's for, has the link (`edit_invitation_url(token)`), and says it expires in 7 days. There is a mailer preview in `test/mailers/previews/`. `from` uses the existing `ApplicationMailer` default. If that is still `from@example.com`, set it to `"Lantern <no-reply@markstarkman.com>"`.

### Pages that require sign-in

- `ApplicationController` includes `Authentication` (generator), so **everything requires sign-in by default**.
- `allow_unauthenticated_access` on: `LandingController`, `SessionsController` (new/create), `PasswordsController`, `InvitationsController`. `/up` is Rails' own controller and is unaffected.
- `HomeController` requires sign-in, and its comment is updated.
- Signed-in user visiting `/session/new`: redirect to `/home` (small addition to the generated controller).

### Layouts

- `Components::Layouts::Public` (existing) is used by landing, sign-in, password reset and invite pages. Its header adds `Link` "Sign in" when signed out, or "Open Lantern" (→ `/home`) when signed in. It reads `authenticated?` (the generator's helper, resumes the session cookie without requiring it).
- New `Components::Layouts::App` is used by signed-in pages (`/home`, `/admin/*`). Its header has the Lantern wordmark (→ `/home`), "Invite people" link (admins only), the user's email in muted text, and the sign-out button. Controllers that require sign-in set `layout -> { Components::Layouts::App }`. Done via a small `SignedInController` base or per-controller (builder's call).
- Every form is built from RubyUI: `Card`, `Form`, `FormField`, `FormFieldLabel`, `FormFieldError`, `Input`, `Button`, `Alert`, `Table`, `Badge`, `Link`. Generate the missing ones with `bin/rails g ruby_ui:component Form Input Table` (check exact names with the `ruby-ui` MCP server), then `bin/rubocop -a`.

### Seeds (development only)

`db/seeds.rb` does nothing outside development. In development it loops over a list of user hashes and idempotently creates each one (`find_or_create_by!(email_address:)`):

| email                     | admin | password    |
| ------------------------- | ----- | ----------- |
| `me@markstarkman.com`     | yes   | `Foobarbaz!12` |
| `member@markstarkman.com` | no    | `Foobarbaz!12` |

Both are _active_ (no invitation timestamps). `bin/setup --reset` and `bin/rails db:seed` produce them. `bin/ci`'s seed step (which runs in the test environment) creates nothing and still passes.

### Mailpit

- `Procfile.dev`: `mail: mailpit --smtp 127.0.0.1:1025 --listen 127.0.0.1:8025`.
- `config/environments/development.rb`: `delivery_method = :smtp`, `smtp_settings = { address: "127.0.0.1", port: 1025 }`, `raise_delivery_errors = true` (so a stopped Mailpit is visible, not silent).
- `bin/setup` (only when it goes on to start `bin/dev`): if `mailpit` isn't on `PATH`, `brew install mailpit` on macOS. Otherwise abort with install instructions (same pattern as the libvips check).
- Inbox at <http://localhost:8025>. Documented in README and root `CLAUDE.md`.
- Test env stays `:test`. CI does not need Mailpit.

## Testing

Minitest + fixtures, per `test/CLAUDE.md`.

- Fixtures `test/fixtures/users.yml`: `admin` (active), `member` (active), `invitee` (invited). Passwords via `BCrypt::Password.create("Foobarbaz!12")`.
- A sign-in helper for integration and system tests (the generator's `SessionTestHelper` if it emits one, otherwise `post session_path` / fill the form).
- Model: each password rule (too short, missing upper, lower, special, fewer than 2 digits, valid), normalization, `invite` (new / already invited / active / invalid), `send_invitation!`, `accept_invitation`, token invalid after resend, after accept and after 7 days (`travel`), and `admin` defaulting false.
- Controller/integration: every route's access rules (signed out → redirect to sign-in. Non-admin → 404 on `/admin/*`. Public pages stay public). Sign-in lands on `/home`, with a return-to URL honored. Invited users can't sign in. Reset not sent for invited users. Invite create/resend sends mail (`assert_enqueued_emails`). Accept happy path signs in. Bad token redirects. Mismatched password → 422. There is no `/sign_up` or `/registrations` route (`assert_raises` / routing test).
- Mailer: invitation email has the right recipient, the subject, and a working link.
- System: sign in → `/home` → sign out. Admin invites → follow the link from the delivered mail → set password → lands on `/home`.
- Seeds: a test that `db/seeds.rb` creates no users outside development.

## Delivery (PR stack, merge bottom first)

0. **This design doc and the plan**, alone in the bottom PR (repo rule: design docs always go first).
1. **Mailpit in `bin/dev`**: `Procfile.dev`, dev SMTP config, `bin/setup` check, docs.
2. **Sign-in with the Rails generator, RubyUI views**: generator output, ERB page views replaced with Phlex views, `App` layout, `/home` behind sign-in, landing header link, dev seeds, tests, docs.
3. **Admin flag and invitations**: migration (`admin`, `invitation_*`), model methods, admin pages, accept flow, mailer, tests, docs.

Each PR passes the review panel (three Opus reviewers) before it's pushed or opened.

## Docs to update

`README.md` (setup: Mailpit, seed logins, how to make an admin, how to invite), root `CLAUDE.md` (project state: models and routes. Commands: Mailpit. Auth convention: everything requires sign-in unless `allow_unauthenticated_access`), `app/components/CLAUDE.md` (the `App` layout), `test/CLAUDE.md` (users fixtures and sign-in helper).

## Calls made during design review

- **Password rules** (Mark): at least 12 characters, with at least one uppercase letter, one lowercase letter, one special character (anything that isn't a letter or digit) and at least 2 digits. Validated on `User` whenever a password is set (accept invite, reset), and checked only when a password was assigned (`unless: -> { password.nil? }`, so whitespace-only passwords are checked too), so other updates don't need a password. Each rule that fails gets its own error message, shown under the password field. The invite's placeholder password must meet these rules too, so it's `"#{SecureRandom.base58(24)}Aa!12"` (`User.placeholder_password`). Seeds and fixtures skip no checks, so their passwords meet the rules.
- **Mailpit check in `bin/setup`** runs only when setup goes on to start `bin/dev` (skipped with `--skip-server`), so `bin/ci` on a machine without Mailpit still works.
- **Production mail** stays a non-goal: in production an invite would show "Invitation sent" while the background job fails. Acceptable until there is a deployment target. Listed in the PR as a known gap.
- **Invite system test** runs jobs inline (it sets `ActiveJob::Base.queue_adapter = :inline` in `setup` and restores it in `teardown`, because `perform_enqueued_jobs` doesn't see jobs enqueued from Capybara's server thread) and reads the link from `ActionMailer::Base.deliveries`, not from Mailpit.

## Left to the builder

Marked "builder's call" above, plus exact copy text, Tailwind spacing, and whether the generated `SessionTestHelper` is kept or replaced.
