# Lantern

Lantern is a personal budgeting tool for keeping track of our spending and planning our budget.

It is a Rails 8.1 application at an early stage: the Rails skeleton, tooling, and CI are in place, but there are no domain features yet. The root page (`LandingController`, `app/views/landing/index.rb`) is a landing page that shows an example budget built from hard-coded sample data.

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
- `db`: a local Postgres server (`bin/db-server`) whose data lives in `tmp/postgres` (created automatically on first run)

The database lives inside the project, so you don't need a system-wide Postgres service. To run Postgres without the rest of the app, for example to run tests, use `mise run db:start` and `mise run db:stop`.

### Git worktrees and databases

Git worktrees share the Postgres server from the main checkout, but each one gets its own databases, whose names end in a short hash of the worktree directory name, e.g. `lantern_test_3f2a9c1e`. The hash keeps every name the same length, well within Postgres' name limit, and the same worktree always gets the same databases. Run `bin/rails db:prepare` once in a new worktree. To see which database a checkout uses, run `bin/rails runner 'puts ActiveRecord::Base.connection_db_config.database'`. To hash a value of your choosing instead of the directory name, set `LANTERN_DB_SUFFIX`. Setting it to an empty string uses the default names.

`bin/dev` works in a worktree too, alongside the main checkout's:

- It doesn't run its own Postgres. It uses the main checkout's server (data in the main checkout's `tmp/postgres`) and starts it in the background if it isn't running. That server keeps running after the worktree's `bin/dev` exits; stop it from the main checkout with `mise run db:stop`.
- It serves on a port of its own instead of 3000: 3001-3999, picked from the worktree's directory name, so it stays the same each time. `bin/dev` prints the URL at startup. Set `PORT` to choose one yourself.
- The main checkout's `bin/dev` skips its `db` process when Postgres is already running, so you can start the two in either order. In that case Ctrl-C won't stop Postgres or run the cleanup below.

Run `initdb`, `mise run db:start` and `mise run db:stop` only from the main checkout: inside a worktree, `mise.toml` points `PGDATA` at the worktree's own `tmp/postgres`.

Stopping Postgres, either with Ctrl-C on `bin/dev` or with `mise run db:stop`, runs `bin/db-cleanup`. It drops those extra worktree and parallel-test databases and keeps `lantern_development` and `lantern_test`. Databases that are still in use are skipped.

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

- `ruby-ui` (`https://www.rubyui.com/mcp`): lets Claude browse and search [RubyUI](https://www.rubyui.com) components and their examples. No API key is needed. Its install and generator commands need the `ruby_ui` gem, which is not in the `Gemfile` yet.
