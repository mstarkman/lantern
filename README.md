# Lantern

Lantern is a personal budgeting tool for keeping track of our spending and planning our budget.

It is a Rails 8.1 application at an early stage: the Rails skeleton, tooling, and CI are in place, but there are no domain features yet. The root page (`LandingController`, `app/views/landing/index.rb`) is a landing page that shows an example budget built from hard-coded sample data. Users sign in at `/session` with an email address and password, and can reset a forgotten password by email at `/passwords/new`. In development that email goes only to Mailpit (http://localhost:8025); no real mail is sent until production mail is set up. There is no sign-up. `/home` is a placeholder for the signed-in home page and requires sign-in.

## Accounts and invitations

There is no sign-up: the app is invite-only. To make an existing user an admin (there is no UI for it):

```sh
bin/rails runner 'User.find_by!(email_address: "you@example.com").update!(admin: true)'
```

Admins invite people at `/admin/invitations` ("Invite people" in the header). Each invitation emails a link that lasts 7 days; resending replaces the old link, and a link works once. The invitee sets a password from the link and is signed in. Invited users can't sign in until they have accepted. Locally, read the emails in Mailpit (http://localhost:8025). Production email delivery isn't set up yet, so invitations and password-reset emails aren't sent in production.

Seed logins (development): `me@markstarkman.com` (admin) / `member@markstarkman.com`, password `Foobarbaz!12` (`bin/rails db:seed`).

## Tech stack

| Area | Choice |
| --- | --- |
| Language / framework | Ruby 4.0.10, Rails 8.1 |
| Database | PostgreSQL 18 |
| Background jobs, cache, websockets | Solid Queue, Solid Cache, Solid Cable (all backed by Postgres, with no Redis) |
| Frontend | Hotwire (Turbo + Stimulus) via importmap (no Node build step), Tailwind CSS, Propshaft |
| UI components | [RubyUI](https://www.rubyui.com) on [Phlex](https://www.phlex.fun): components are generated into `app/components/ruby_ui/` and edited there |
| Tests | Minitest with fixtures; system tests use Selenium with headless Chrome |
| Lint / security | RuboCop (rails-omakase style), Brakeman, bundler-audit, importmap audit |

## Prerequisites

- [mise](https://mise.jdx.dev), which installs the Ruby and Postgres versions pinned in `mise.toml`. Run `mise install` in the repo.
- Google Chrome, for system tests.
- libvips, for Active Storage image variants. `bin/setup` checks for it and runs `brew install vips` on macOS if it's missing. On Linux, install it yourself (`sudo apt-get install libvips`).
- [Mailpit](https://mailpit.axllent.org), which catches the email the app sends in development. `bin/setup` installs it with Homebrew on macOS if it's missing. Elsewhere, see https://mailpit.axllent.org/docs/install/.

## Getting started

```sh
mise install     # Ruby + Postgres
bin/setup        # installs gems, prepares the databases, and starts the dev server
```

The app runs at http://localhost:3000. Once you've run setup, use `bin/dev` to start the app.

### What `bin/dev` runs

`bin/dev` uses foreman to start the processes in `Procfile.dev`:

- `web`: the Rails server
- `css`: Tailwind in watch mode
- `mail`: Mailpit, which catches every email the app sends in development. Read them at http://localhost:8025.
- `db`: a local Postgres server whose data lives in `tmp/postgres` (created automatically on first run). It's skipped when the server is already running, for example after `mise run db:start`.

The databases are `lantern_development` and `lantern_test`.

The database lives inside the project, so you don't need a system-wide Postgres service. To run Postgres without the rest of the app, for example to run tests, use `mise run db:start` and `mise run db:stop`.

## Running tests and checks

```sh
bin/rails test                             # unit and integration tests
bin/rails test test/models/foo_test.rb:12  # a single test by line number
bin/rails test:system                      # browser tests (headless Chrome)
bin/rubocop                                # style
bin/ci                                     # everything CI runs, except system tests
```

Postgres must be running for any of the test commands.

## Conventions

- **Tests use Minitest and fixtures only.** No RSpec, FactoryBot, Mocha, WebMock or other test gems. Minitest 6 no longer includes `Minitest::Mock` or `stub`, so `test/CLAUDE.md` describes how to fake dependencies without them.
- **New dependencies need approval.** Write the code yourself using Rails and the gems already in the `Gemfile`, and get the maintainer's sign-off before adding a gem or importmap package.
- **Infrastructure code lives in `lib/`** and is namespaced under `Lantern`: `lib/bank_import/csv_reader.rb` would define `Lantern::BankImport::CsvReader`. Domain code stays in `app/`.
- **UI is built with RubyUI.** Add a component with `bin/rails g ruby_ui:component <Name>` (for example `Card Badge`) instead of hand-writing the markup. See `app/components/CLAUDE.md`.
- **Rails generators don't create helper files** (`config/initializers/generators.rb`).
- **Before committing,** `bin/rubocop` and `bin/rails test` must pass, plus `bin/rails test:system` for any UI change.
- **All changes go through pull requests**, made from a branch. The maintainer reviews and merges. Keep each PR to one concern: work with several parts goes up as a stack of small PRs, each one targeting the branch of the PR below it, with the bottom one targeting `main`. When the work has a design doc or plan, it goes alone in that bottom PR, so the design is reviewed before any code. PRs that Claude opens pass a three-reviewer review panel (a user-level Claude skill) before they are pushed.
- **Keep docs current.** Material changes update this README and the relevant `CLAUDE.md` files in the same commit.

## CI

GitHub Actions (`.github/workflows/ci.yml`) runs on every pull request and every push to `main`: Brakeman, bundler-audit, importmap audit, RuboCop, unit tests, and system tests. Screenshots from failed system tests are uploaded as a build artifact.

## Deployment

A production `Dockerfile` is included (Rails default, served through Thruster). There is no deployment target configured yet. In production the app expects `RAILS_MASTER_KEY` and `LANTERN_DATABASE_PASSWORD`, and four databases: `lantern_production`, plus `_cache`, `_queue` and `_cable`.

## Working with Claude Code

`CLAUDE.md` at the repo root, together with any `CLAUDE.md` files in subdirectories, holds guidance for Claude Code. When you change setup steps, commands, or conventions, update this README and the relevant `CLAUDE.md`.

`.mcp.json` configures the project's MCP servers, which Claude Code offers to enable the first time you open the repo:

- `ruby-ui` (`https://www.rubyui.com/mcp`): lets Claude browse and search [RubyUI](https://www.rubyui.com) components and their examples. No API key is needed. Its install and generator commands need the `ruby_ui` gem, which is not in the `Gemfile` yet. `.claude/settings.json` allows every tool on this server (`mcp__ruby-ui`), so Claude Code doesn't ask permission each time it calls one. They only read documentation.
