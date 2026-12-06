# Lantern

Lantern is a personal budgeting tool for keeping track of our spending and planning our budget.

It is a Rails 8.1 application at an early stage: the Rails skeleton, tooling, and CI are in place, but there are no domain features yet. The root page (`LandingController`, `app/views/landing/index.rb`) is a landing page that shows an example budget built from hard-coded sample data. Users can sign in with WorkOS (see below) and land on a placeholder home page.

## Tech stack

| Area | Choice |
| --- | --- |
| Language / framework | Ruby 4.0.10, Rails 8.1 |
| Database | PostgreSQL 18 |
| Background jobs, cache, websockets | Solid Queue, Solid Cache, Solid Cable (all backed by Postgres, with no Redis) |
| Frontend | Hotwire (Turbo + Stimulus) via importmap (no Node build step), Tailwind CSS, Propshaft |
| UI components | [RubyUI](https://www.rubyui.com) on [Phlex](https://www.phlex.fun): components are generated into `app/components/ruby_ui/` and edited there |
| Sign-in | [WorkOS AuthKit](https://workos.com/docs/authkit) via the `workos` gem (sign-in and sign-out only) |
| Tests | Minitest with fixtures; system tests use Selenium with headless Chrome |
| Lint / security | RuboCop (rails-omakase style), Brakeman, bundler-audit, importmap audit |

## Prerequisites

- [mise](https://mise.jdx.dev), which installs the Ruby and Postgres versions pinned in `mise.toml`. Run `mise install` in the repo.
- Google Chrome, for system tests.
- libvips, for Active Storage image variants. `bin/setup` checks for it and runs `brew install vips` on macOS if it's missing. On Linux, install it yourself (`sudo apt-get install libvips`).

## Getting started

```sh
mise install     # Ruby + Postgres
bin/setup        # installs gems, prepares the databases, and starts the dev server
```

The app runs at http://localhost:3000 (a worktree uses its own port; see below). Once you've run setup, use `bin/dev` to start the app.

### What `bin/dev` runs

`bin/dev` uses foreman to start the processes in `Procfile.dev`:

- `web`: the Rails server
- `css`: Tailwind in watch mode
- `jobs`: the Solid Queue worker (`bin/jobs`), which runs background jobs. Development uses Solid Queue, as production does, with its own database (`lantern_development_queue`, or `lantern_development_<hash>_queue` in a worktree)
- `db`: a local Postgres server (`bin/db-server`) whose data lives in the main checkout's `tmp/postgres` (created automatically on first run). It's skipped when the server is already running.

The database lives inside the project, so you don't need a system-wide Postgres service. To run Postgres without the rest of the app, for example to run tests, use `mise run db:start` and `mise run db:stop`.

### Git worktrees and databases

Git worktrees share the Postgres server from the main checkout, but each one gets its own databases, whose names end in a short hash of the worktree directory name, e.g. `lantern_test_3f2a9c1e`. The hash keeps every name the same length, well within Postgres' name limit, and the same worktree always gets the same databases. Run `bin/rails db:prepare` once in a new worktree. To see which database a checkout uses, run `bin/rails runner 'puts ActiveRecord::Base.connection_db_config.database'`. To hash a value of your choosing instead of the directory name, set `LANTERN_DB_SUFFIX`. Setting it to an empty string uses the default names.

Run `bin/dev` in any checkout, the main one or a worktree. Each checkout has a `.env` file (gitignored) with its settings, written by `bin/setup-env` (which `bin/dev` and `bin/setup` run for you; run it yourself right after `git worktree add` so mise picks up the settings straight away):

```sh
PORT=3451                                       # 3000 in the main checkout; 3001-3999 in a worktree, from its directory name
PGDATA=/path/to/lantern/tmp/postgres            # always the main checkout's cluster, shared by every checkout
```

Edit `.env` to change them, or delete it and run `bin/setup-env` to write it again. foreman passes it to every process, and `mise.toml` loads it too, so `mise run db:start` and `mise run db:stop` act on the shared server from any checkout.

On each run, `bin/dev`:

- uses the Postgres server if it's already running. Otherwise the main checkout runs it as the `db` process, and a worktree starts it in the background, where it keeps running until `mise run db:stop`;
- runs `bin/rails db:prepare` when the server was already up (always the case in a worktree), so a new worktree needs no separate setup;
- prints the URL it serves on.

Stopping Postgres, either with Ctrl-C on `bin/dev` or with `mise run db:stop`, runs `bin/db-cleanup`. It drops those extra worktree and parallel-test databases and keeps `lantern_development`, `lantern_development_queue` and `lantern_test`. Databases that are still in use are skipped.

## Sign-in with WorkOS

Lantern signs people in with [WorkOS AuthKit](https://workos.com/docs/authkit), using the `workos` gem. Accounts live in WorkOS. Lantern keeps a local copy of each person's profile in the `users` table (WorkOS user ID, email, first and last name), created the first time they sign in. People change their name and email on the settings page (`/settings`): Lantern saves the change and a Solid Queue job (`PushUserToWorkosJob`) sends it to WorkOS, so `bin/dev`'s `jobs` process has to be running for WorkOS to get it. The table also has an `admin` flag that is set only from the Rails console: `bin/rails runner 'User.find_by!(email: "you@example.com").update!(admin: true)'`. Admins get an Admin link to `/admin`, whose "Sync WorkOS" button queues a job (`PullUsersFromWorkosJob`) that copies every Lantern user's name and email from WorkOS, for changes made in the WorkOS dashboard. AuthKit hosts the sign-in page. Lantern starts sign-in at `/auth/login`, receives WorkOS's redirect at `/auth/callback`, and signs out with `DELETE /auth/logout`. After sign-in, users land on `/home`.

The "Lantern" AuthKit application in the WorkOS **Staging** environment has these URLs registered for local development:

| WorkOS setting | Value |
| --- | --- |
| Redirect URIs | `http://localhost:3000/auth/callback` (default), `http://localhost:*/auth/callback` (worktree ports) |
| Sign-out URIs | `http://localhost:3000/` (default), `http://localhost:*/` |
| Initiate login URI | `http://localhost:3000/auth/login` |

The sign-in page is hosted by WorkOS and branded there (name, colors, theme) to match Lantern. When you change Lantern's theme, update that branding too; `app/components/CLAUDE.md` lists the current values and how to change them.

Production needs its own AuthKit application in the WorkOS Production environment, with `https://` URLs for the deployed host (WorkOS rejects `http` and `localhost` there).

To sign in locally, add these to the main checkout's `.env`. `bin/setup-env` copies them into each new worktree's `.env`; for a worktree that already has a `.env`, add them there yourself.

```sh
WORKOS_API_KEY=sk_test_...                       # a Staging API key, from the WorkOS dashboard
WORKOS_CLIENT_ID=client_01M94CTKEMQ71EYVZEH7G86XN5   # the Lantern application's client ID (Staging)
WORKOS_COOKIE_PASSWORD=...                       # at least 32 bytes: ruby -rsecurerandom -e 'puts SecureRandom.base64(32)'
```

Restart `bin/dev` after changing `.env`. Pages that don't need a signed-in user work without these settings. `/auth/login` raises `Lantern::Auth::Authkit::NotConfigured`, naming what's missing, until they're set. Tests never call WorkOS (see `test/CLAUDE.md`).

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
- **Infrastructure code lives in `lib/`** and is namespaced under `Lantern`: `lib/database/suffix.rb` defines `Lantern::Database::Suffix`. Domain code stays in `app/`.
- **UI is built with RubyUI.** Add a component with `bin/rails g ruby_ui:component <Name>` (for example `Card Badge`) instead of hand-writing the markup. See `app/components/CLAUDE.md`.
- **Rails generators don't create helper files** (`config/initializers/generators.rb`).
- **Before committing,** `bin/rubocop` and `bin/rails test` must pass, plus `bin/rails test:system` for any UI change.
- **All changes go through pull requests**, made from a branch, usually in a git worktree. The maintainer reviews and merges. Keep each PR to one concern: work with several parts goes up as a stack of small PRs, each one targeting the branch of the PR below it, with the bottom one targeting `main`.
- **Keep docs current.** Material changes update this README and the relevant `CLAUDE.md` files in the same commit.

## CI

GitHub Actions (`.github/workflows/ci.yml`) runs on every pull request and every push to `main`: Brakeman, bundler-audit, importmap audit, RuboCop, unit tests, and system tests. Screenshots from failed system tests are uploaded as a build artifact.

## Deployment

A production `Dockerfile` is included (Rails default, served through Thruster). There is no deployment target configured yet. In production the app expects `RAILS_MASTER_KEY` and `LANTERN_DATABASE_PASSWORD`, and four databases: `lantern_production`, plus `_cache`, `_queue` and `_cable`.

## Working with Claude Code

`CLAUDE.md` at the repo root, together with any `CLAUDE.md` files in subdirectories, holds guidance for Claude Code. When you change setup steps, commands, or conventions, update this README and the relevant `CLAUDE.md`.

`.mcp.json` configures the project's MCP servers, which Claude Code offers to enable the first time you open the repo:

- `ruby-ui` (`https://www.rubyui.com/mcp`): lets Claude browse and search [RubyUI](https://www.rubyui.com) components and their examples. No API key is needed. Its install and generator commands need the `ruby_ui` gem, which is not in the `Gemfile` yet. `.claude/settings.json` allows every tool on this server (`mcp__ruby-ui`), so Claude Code doesn't ask permission each time it calls one. They only read documentation.
- `workos` (`https://mcp.workos.com/mcp`): lets Claude manage a WorkOS workspace (organizations, connections, users, SSO settings) as your dashboard account. There's no API key. The first time it connects, Claude Code opens a WorkOS sign-in and consent page in your browser. Run `/mcp` in Claude Code to check the connection or sign in again. Its tools can change data, so `.claude/settings.json` lists `mcp__workos` under `permissions.ask`: Claude Code asks before every call, even if your personal settings allow it.
