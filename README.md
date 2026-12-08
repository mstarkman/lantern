# Lantern

Lantern is a personal budgeting tool for keeping track of our spending and planning our budget.

It is a Rails 8.1 application at an early stage: the Rails skeleton, tooling, and CI are in place, but there are no domain features yet. The root page (`LandingController`, `app/views/landing/index.rb`) is a landing page that shows an example budget built from hard-coded sample data. Users sign in at `/session` with an email address and password, and can reset a forgotten password by email at `/passwords/new`. In development that email goes only to Mailpit (http://localhost:8025); no real mail is sent until production mail is set up. There is no sign-up. `/dashboard` is a placeholder for the signed-in dashboard and requires sign-in. Every user has a first and last name: invitees enter theirs when they accept, and anyone signed in without one is sent to Settings (`/settings/edit`) until they add it.

## Accounts and invitations

There is no sign-up: the app is invite-only. To make an existing user an admin (there is no UI for it):

```sh
bin/rails runner 'User.find_by!(email_address: "you@example.com").update!(admin: true)'
```

Admins see everyone, invite people, edit a user's name and email, and remove users on the Manage users page at `/admin/users` ("Manage users" in the menu under your name, at the bottom of the sidebar). Changing a pending invitation's email sends a fresh invitation. Admins can't remove themselves. Each invitation emails a link that lasts 7 days; resending replaces the old link, and a link works once. The invitee enters their name and a password from the link and is signed in. Invited users can't sign in until they have accepted. Locally, read the emails in Mailpit (http://localhost:8025). Production email delivery isn't set up yet, so invitations and password-reset emails aren't sent in production.

For development sign-in users and their password, see `db/seeds.rb` (load them with `bin/rails db:seed`). The seeds also add two sample users (one with each fixed theme) and a pending invitation, without sending email.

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
- **All changes go through pull requests**, made from a branch. The maintainer reviews and merges. Keep each PR to one concern: work with several parts goes up as a stack of small PRs, each one targeting the branch of the PR below it, with the bottom one targeting `main`. When the work has a design doc or plan, it goes alone in that bottom PR, so the design is reviewed before any code. PRs that Claude opens pass a three-reviewer review panel (a user-level Claude skill) before they are pushed, and every PR that changes the UI links to a page of screenshots (a claude.ai artifact) of each page and state it adds or changes (fixture data only, since the PR is public).
- **Keep docs current.** Material changes update this README and the relevant `CLAUDE.md` files in the same commit.

## CI

GitHub Actions (`.github/workflows/ci.yml`) runs on every pull request and every push to `main`: Brakeman, bundler-audit, importmap audit, RuboCop, unit tests, and system tests. Screenshots from failed system tests are uploaded as a build artifact.

## Deployment

Production will run on a VPS with [Coolify](https://coolify.io). The repo has a production `Dockerfile` (the Rails default, served through Thruster on port 80), and `bin/docker-entrypoint` runs `bin/rails db:prepare` before the server starts. Production uses four PostgreSQL databases: `lantern_production`, plus `_cache`, `_queue` and `_cable`.

### Checklist: getting to production

Work through these in order. Items marked **(Claude)** are code changes; ask Claude Code for each one, and it opens a PR.

**1. Decide**

- [ ] The app's domain (for example `lantern.markstarkman.com`) and a domain for the Coolify dashboard (for example `coolify.markstarkman.com`). Several steps below need them.
- [ ] An email provider with SMTP (for example Postmark, Resend or Amazon SES). Invitations and password resets depend on it.
- [ ] Somewhere off the server for backups: S3-compatible storage (for example Backblaze B2, Cloudflare R2 or Amazon S3).

**2. Server and Coolify**

- [ ] Rent a VPS running Ubuntu LTS or Debian. Coolify's minimum is 2 CPU cores, 2 GB RAM and 10 GB of disk (amd64 or arm64). Coolify builds the Docker image on the same server, so more RAM makes builds safer.
- [ ] Harden SSH: key login only (`PasswordAuthentication no`). Coolify manages its own server over SSH as root with a key, so set `PermitRootLogin prohibit-password`, not `no`. Turn on automatic security updates (`unattended-upgrades` on Ubuntu or Debian).
- [ ] Use the VPS provider's firewall (for example Hetzner's or DigitalOcean's cloud firewall), not `ufw`. Docker publishes its ports past `ufw`, so a port closed in `ufw` can still be open. Open ports 22, 80, 443, 8000, 6001 and 6002.
- [ ] As root (`sudo -i`), install Coolify: `curl -fsSL https://cdn.coollabs.io/coolify/install.sh | bash`. Open `http://<server-ip>:8000` and create the admin account straight away.
- [ ] Add DNS A records for both domains, pointing at the server's IP.
- [ ] In Coolify, give the dashboard its domain. Once it loads over HTTPS, close ports 8000, 6001 and 6002 in the provider's firewall. From another machine, check that `http://<server-ip>:8000` no longer answers.
- [ ] Connect GitHub as a source (a GitHub App), so Coolify deploys on every push to `main`. That deploy doesn't wait for CI to pass, so merge only green PRs.

**3. Code changes before the first deploy (Claude)**

- [ ] **Database connection.** `config/database.yml` gives production no host and hard-codes the user `lantern`. Read the host, user and password from environment variables, so all four databases point at Coolify's PostgreSQL. The PR names the variables to set in step 4.
- [ ] **Outgoing email.** In `config/environments/production.rb`, turn on `smtp_settings` from Rails credentials, and replace the mailer link host `example.com` with the app's domain, over `https`.
- [ ] **Allowed hosts.** Set `config.hosts` to the app's domain, so requests for other hosts are refused. Also exclude `/up` from that check (the commented `host_authorization` line in the same file). Otherwise Coolify's health check, which calls the container directly, gets a 403 and the deploy fails.

**4. Coolify resources**

- [ ] Create a project with a production environment.
- [ ] Add a PostgreSQL database resource, version 18 to match development. Keep it private (no public port). Note its internal connection details for the app's environment variables. PostgreSQL 18's Docker image keeps its data in a different folder from earlier versions, so check that the data lands in Coolify's volume. In the database container's terminal, run `psql -U <user> -c 'show data_directory'`. The path it prints must sit inside the mount path shown in the resource's storage settings. If it doesn't, the data lives in a throwaway volume and is lost when the container is recreated.
- [ ] Add the application from the GitHub repo:
  - build pack **Dockerfile**;
  - **Ports Exposes** `80`;
  - the app's domain, with `https://` (Coolify gets the Let's Encrypt certificate);
  - health check path `/up`.
- [ ] Set the app's environment variables, as runtime variables only (not available at build time; the Dockerfile doesn't need them):
  - `RAILS_MASTER_KEY`: the contents of `config/master.key`, which is never committed;
  - the database variables from step 3;
  - `SOLID_QUEUE_IN_PUMA=1`, so Puma also runs the Solid Queue worker that sends invitation and reset emails.

  Redeploy after changing a variable, so the running container picks it up.
- [ ] Add persistent storage mounted at `/rails/storage`, for files the app uploads with Active Storage. Nothing uses uploads yet, but without the volume they would be lost on every deploy. The container runs as user 1000 (`rails`), so the volume must be writable by uid 1000. Database backups don't include this volume.
- [ ] At the email provider:
  - verify `markstarkman.com` as a sending domain (mail is sent from `no-reply@markstarkman.com`). Add the SPF and DKIM records it gives you, and a DMARC record of your own. If the domain already has an SPF record, add the provider to it, because a second SPF record breaks SPF for the whole domain;
  - add its SMTP username and password with `bin/rails credentials:edit`. That changes `config/credentials.yml.enc`, which ships through a PR like any other change.

**5. First deploy**

- [ ] Deploy. `db:prepare` creates and migrates all four databases, so the database user needs permission to create databases.
- [ ] Check that `https://<app-domain>/up` returns 200.
- [ ] Create the first admin. Seeds only run in development, so production starts with no users. In Coolify's terminal for the app container, run `bin/rails console`, then:

  ```ruby
  require "io/console"
  User.create!(email_address: "me@markstarkman.com", first_name: "Mark", last_name: "Starkman",
               password: IO.console.getpass("Password: "), admin: true)
  ```

  `getpass` reads the password without echoing it, so it isn't saved in the console's history. It must be at least 12 characters, with an uppercase letter, a lowercase letter, a special character and at least 2 digits. If `IO.console` is `nil` (the terminal has no TTY), create the user with `password: SecureRandom.hex(16) + "aA1!2"` instead, then set your real password through "Forgot password" on the sign-in page.
- [ ] Once the SMTP credentials PR from step 4 has deployed, sign in, invite another address you own, and confirm the email arrives with a link on the app's domain.
- [ ] Schedule daily database backups to the S3 storage from step 1. Make sure the schedule includes `lantern_production`, which holds the real data; the cache, queue and cable databases can be rebuilt. A local backup alone doesn't survive losing the server.
- [ ] Prove the backups work. Download the latest `lantern_production` backup and load it into a scratch database with `pg_restore` (for example in the database container's terminal). Check that `users` has your admin row, then drop the scratch database.
- [ ] Turn on Coolify's notifications for failed deploys and health checks. Add an outside uptime check on `https://<app-domain>/up`.

## Working with Claude Code

`CLAUDE.md` at the repo root, together with any `CLAUDE.md` files in subdirectories, holds guidance for Claude Code. When you change setup steps, commands, or conventions, update this README and the relevant `CLAUDE.md`.

`.mcp.json` configures the project's MCP servers, which Claude Code offers to enable the first time you open the repo:

- `ruby-ui` (`https://www.rubyui.com/mcp`): lets Claude browse and search [RubyUI](https://www.rubyui.com) components and their examples. No API key is needed. Its install and generator commands need the `ruby_ui` gem, which is not in the `Gemfile` yet. `.claude/settings.json` allows every tool on this server (`mcp__ruby-ui`), so Claude Code doesn't ask permission each time it calls one. They only read documentation.
