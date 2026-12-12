# Lantern

Lantern is a personal budgeting tool for keeping track of our spending and planning our budget.

It's a Rails 8.1 app at an early stage. Today you can:

- sign in (invite only) and reset a forgotten password by email
- see the budgets you belong to on the dashboard and open each one (a budget page shows only its name so far)
- set your name and theme in Settings (anyone without a name is asked for one first), and, as an app admin, invite and manage users

A budget is shared by one or more people, each a normal member or a budget admin. There's no page for creating budgets yet, so make them in the console. The public landing page shows an example budget with sample data.

## Accounts and invitations

There is no sign-up: the app is invite-only. To make an existing user an admin (there is no UI for it):

```sh
bin/rails runner 'User.find_by!(email_address: "you@example.com").update!(admin: true)'
```

Admins see everyone, invite people, edit a user's name and email, and remove users on the Manage users page at `/admin/users` ("Manage users" in the menu under your name, at the bottom of the sidebar). Changing a pending invitation's email sends a fresh invitation. Admins can't remove themselves. Each invitation emails a link that lasts 7 days; resending replaces the old link, and a link works once. The invitee enters their name and a password from the link and is signed in. Invited users can't sign in until they have accepted. Locally, read the emails in Mailpit (http://localhost:8025). Production email delivery isn't set up yet, so invitations and password-reset emails aren't sent in production.

Admins create and manage budgets on the Manage budgets page at `/admin/budgets` ("Manage budgets" in the same menu). A new budget needs a name and a first member, who becomes its admin. Each budget's page renames it, adds people (as members or budget admins), switches them between member and admin, and removes them. A budget always keeps at least one admin there; if removing a user leaves a budget with no admin, the list marks it "No admin". Budgets can't be deleted from the app.

Each budget has a Requests page (open it from the budget's page) for what people want to spend money on, one month at a time: the last six months, this month and next. Filter by who requested, see the month's total, add, edit or delete requests, and mark them complete straight from the list (any member of the budget can). Dates follow US Eastern time.

For development sign-in users and their password, see `db/seeds.rb` (load them with `bin/rails db:seed`). The seeds also add two sample users (one with each fixed theme), a pending invitation (without sending email), and a "Household" budget shared by the admin and the member.

## Tech stack

| Area | Choice |
| --- | --- |
| Language / framework | Ruby 4.0.10, Rails 8.1 |
| Database | SQLite (one file per database, in `storage/`) |
| Background jobs, cache, websockets | Solid Queue, Solid Cache, Solid Cable (all backed by SQLite, with no Redis) |
| Frontend | Hotwire (Turbo + Stimulus) via importmap (no Node build step), Tailwind CSS, Propshaft |
| UI components | [RubyUI](https://www.rubyui.com) on [Phlex](https://www.phlex.fun): components are generated into `app/components/ruby_ui/` and edited there |
| Tests | Minitest with fixtures; system tests use Selenium with headless Chrome |
| Lint / security | RuboCop (rails-omakase style), Brakeman, bundler-audit, importmap audit |

## Prerequisites

- [mise](https://mise.jdx.dev), which installs the Ruby version pinned in `mise.toml`. Run `mise install` in the repo.
- Google Chrome, for system tests.
- libvips, for Active Storage image variants. `bin/setup` checks for it and runs `brew install vips` on macOS if it's missing. On Linux, install it yourself (`sudo apt-get install libvips`).
- [Mailpit](https://mailpit.axllent.org), which catches the email the app sends in development. `bin/setup` installs it with Homebrew on macOS if it's missing. Elsewhere, see https://mailpit.axllent.org/docs/install/.
- The [1Password CLI](https://developer.1password.com/docs/cli/get-started/) (`op`), only for editing production credentials (see "Production credentials"). `bin/setup` installs it with Homebrew on macOS if it's missing.

## Getting started

```sh
mise install     # Ruby
bin/setup        # installs gems, prepares the databases, and starts the dev server
```

The app runs at http://localhost:3000. Once you've run setup, use `bin/dev` to start the app.

If you have [just](https://just.systems) (`brew install just`), the `justfile` has shortcuts: run `just` to list them, and `just dev` (or `just d`) to run `bin/dev`.

### What `bin/dev` runs

`bin/dev` uses foreman to start the processes in `Procfile.dev`:

- `web`: the Rails server
- `css`: Tailwind in watch mode
- `mail`: Mailpit, which catches every email the app sends in development. Read them at http://localhost:8025.

The database is SQLite, so there's no database server to run. The databases are files in `storage/` (`development.sqlite3` and `test.sqlite3`), which git ignores. To start over, run `bin/setup --reset`.

## Running tests and checks

```sh
bin/rails test                             # unit and integration tests
bin/rails test test/models/foo_test.rb:12  # a single test by line number
bin/rails test:system                      # browser tests (headless Chrome)
bin/rubocop                                # style
bin/ci                                     # everything CI runs, except system tests
```

## Conventions

- **Tests use Minitest and fixtures only.** No RSpec, FactoryBot, Mocha, WebMock or other test gems. Minitest 6 no longer includes `Minitest::Mock` or `stub`, so `test/CLAUDE.md` describes how to fake dependencies without them.
- **New dependencies need approval.** Write the code yourself using Rails and the gems already in the `Gemfile`, and get the maintainer's sign-off before adding a gem or importmap package.
- **Infrastructure code lives in `lib/`** and is namespaced under `Lantern`: `lib/bank_import/csv_reader.rb` would define `Lantern::BankImport::CsvReader`. Domain code stays in `app/`.
- **UI is built with RubyUI.** Add a component with `bin/rails g ruby_ui:component <Name>` (for example `Card Badge`) instead of hand-writing the markup. See `app/components/CLAUDE.md`.
- **Rails generators don't create helper files** (`config/initializers/generators.rb`).
- **Before committing,** `bin/rubocop` and `bin/rails test` must pass, plus `bin/rails test:system` for any UI change.
- **All changes go through pull requests**, made from a branch. The maintainer reviews and merges. Keep each PR to one concern: work with several parts goes up as a stack of small PRs, each one targeting the branch of the PR below it, with the bottom one targeting `main`. When the work has a design doc or plan, it goes alone in that bottom PR, so the design is reviewed before any code. For UI work, Claude first shows the maintainer screenshots of an uncommitted prototype (a claude.ai artifact) and waits for approval before writing any code it will commit. PRs that Claude opens pass a review panel (a user-level Claude skill: three reviewers, plus a Rails expert for code PRs) before they are pushed, and every PR that changes the UI links to a page of screenshots (a claude.ai artifact) of each page and state it adds or changes (fixture data only, since the PR is public).
- **Keep docs current.** Material changes update this README and the relevant `CLAUDE.md` files in the same commit.

## CI

GitHub Actions (`.github/workflows/ci.yml`) runs on every pull request and every push to `main`: Brakeman, bundler-audit, importmap audit, RuboCop, unit tests, and system tests. Screenshots from failed system tests are uploaded as a build artifact.

## Deployment

Production will run on a VPS with [Coolify](https://coolify.io). The repo has a production `Dockerfile` (the Rails default, served through Thruster on port 80), and `bin/docker-entrypoint` runs `bin/rails db:prepare` before the server starts. Production uses four SQLite databases, all in `storage/` (the Rails default): `production.sqlite3` holds the app's data, and `production_cache`, `production_queue` and `production_cable` back Solid Cache, Solid Queue and Solid Cable. In the container that folder is `/rails/storage`, which must be a persistent volume. We don't use Coolify's SQLite database resource (it's experimental and meant for Docker Compose apps): the app's own volume holds the database files.

SQLite is a file on the server's disk, so production runs as a single container on one server. Don't add replicas or scale it across servers. During a deploy, Coolify briefly runs the old and new containers side by side on the same volume while the new one passes its health check. That's safe, because both run on the same host and SQLite's file locks work across them.

### Production credentials

Production has its own encrypted credentials file, `config/credentials/production.yml.enc`, committed like any other file (the first run of the recipe below creates it). Once it exists, production reads only that file, not `config/credentials.yml.enc` (the two aren't merged), so it has its own `secret_key_base`. Development and test keep using `config/credentials.yml.enc` and `config/master.key`.

The production key is never in the repo or on disk. It lives in 1Password, as the `password` field of a Password item named **Lantern production credentials key** in the **Private** vault, and on the server as Coolify's `RAILS_MASTER_KEY`. Some 1Password accounts name their built-in vault **Personal** instead: if yours does, or the item is anywhere else, set `LANTERN_PRODUCTION_KEY_REF` to its secret reference (for example `op://Personal/Lantern production credentials key/password`).

- **Edit them:** `just credentials-production-edit`. It reads the key with the 1Password CLI, which `bin/setup` installs on macOS (then turn on its app integration in 1Password's Developer settings), passes it to `bin/rails credentials:edit --environment production` as `RAILS_MASTER_KEY`, and opens your `$EDITOR`. Commit the changed `production.yml.enc` in a PR.
- **First time only, before the file exists:** create the key, then run the recipe, which creates the file with a fresh `secret_key_base`:

  ```sh
  bin/rails runner 'print ActiveSupport::EncryptedFile.generate_key' | pbcopy
  ```

  Paste it into the new 1Password item's password field, clear the clipboard (`pbcopy </dev/null`), then run `just credentials-production-edit`. Don't run `bin/rails credentials:edit --environment production` without the key set: with no file yet, Rails would generate a different key and save it to `config/credentials/production.key` (git ignores it).
- **On the server:** set Coolify's `RAILS_MASTER_KEY` to the same value from 1Password, with no spaces or newline around it. Do this only once `production.yml.enc` is on `main`: before that, production would try to decrypt `config/credentials.yml.enc` with this key and fail to boot.
- **Check it:** in Coolify's terminal for the app container, `bin/rails runner 'p Rails.application.credentials.config.keys'` lists the production credentials' top-level keys (for example `:secret_key_base` and `:resend`) without their values. A wrong key fails the boot and the `/up` health check instead.
- **Lost or leaked key:** 1Password and Coolify each hold a copy, so losing one is recoverable from the other. To replace the key, print the current contents with `bin/rails credentials:show --environment production` (old key in `RAILS_MASTER_KEY`), delete `production.yml.enc`, create a new key, recreate the file with the recipe, and copy the other secrets back in (not the old `secret_key_base`: keep the new one the recipe generates). If both copies are lost, recreate the file the same way and enter every production secret again. Either way the new file gets a new `secret_key_base`, which signs everyone out and voids open invitation and password-reset links. If the key leaked, also replace every secret in the file at its provider (for example a new Resend API key), because older versions of `production.yml.enc` stay in git history and the leaked key still decrypts them. `credentials:show` prints secrets to your terminal, so clear its scrollback afterwards.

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

- [ ] **Production credentials** (you run this part, since Claude can't reach your 1Password). Create the production key in 1Password and run `just credentials-production-edit` once (see "Production credentials"), then merge the PR that adds `config/credentials/production.yml.enc`. It must be on `main` before the first deploy, because Coolify's `RAILS_MASTER_KEY` is this key.
- [ ] **Outgoing email.** In `config/environments/production.rb`, turn on `smtp_settings` from Rails credentials, and replace the mailer link host `example.com` with the app's domain, over `https`.
- [ ] **Allowed hosts.** Set `config.hosts` to the app's domain, so requests for other hosts are refused. Also exclude `/up` from that check (the commented `host_authorization` line in the same file). Otherwise Coolify's health check, which calls the container directly, gets a 403 and the deploy fails.

**4. Coolify resources**

- [ ] Create a project with a production environment.
- [ ] Add the application from the GitHub repo:
  - build pack **Dockerfile**;
  - **Ports Exposes** `80`;
  - the app's domain, with `https://` (Coolify gets the Let's Encrypt certificate);
  - health check path `/up`.
- [ ] Set the app's environment variables, as runtime variables only (not available at build time; the Dockerfile doesn't need them):
  - `RAILS_MASTER_KEY`: the production credentials key from 1Password (see "Production credentials" above), not `config/master.key`. Set it only once `config/credentials/production.yml.enc` is on `main` (step 3);
  - `SOLID_QUEUE_IN_PUMA=1`, so Puma also runs the Solid Queue worker that sends invitation and reset emails.

  `RAILS_ENV=production` is already set by the `Dockerfile`, so you don't need to add it. Redeploy after changing a variable, so the running container picks it up.
- [ ] Before the first deploy, add persistent storage: a **Volume Mount** with destination path `/rails/storage`. It holds the four SQLite databases and any files uploaded with Active Storage. Without it, every deploy starts with an empty database. The container runs as user 1000 (`rails`), and the image's `storage/` folder is owned by that user, so a new Docker volume is too. If the app logs `SQLite3::CantOpenException`, the volume isn't writable by uid 1000: use a Volume Mount, not a bind mount to a host folder owned by root.
- [ ] At the email provider:
  - verify `markstarkman.com` as a sending domain (mail is sent from `no-reply@markstarkman.com`). Add the SPF and DKIM records it gives you, and a DMARC record of your own. If the domain already has an SPF record, add the provider to it, because a second SPF record breaks SPF for the whole domain;
  - add its SMTP username and password to the production credentials with `just credentials-production-edit` (see "Production credentials" above). That changes `config/credentials/production.yml.enc`, which ships through a PR like any other change.

**5. First deploy**

- [ ] Deploy. `db:prepare` creates and migrates all four databases as files in `/rails/storage`. In Coolify's terminal for the app container, `ls -l storage` should list `production.sqlite3` and the cache, queue and cable files, owned by `rails`.
- [ ] Check that `https://<app-domain>/up` returns 200.
- [ ] Create the first admin. Seeds only run in development, so production starts with no users. In Coolify's terminal for the app container, run `bin/rails console`, then:

  ```ruby
  require "io/console"
  User.create!(email_address: "me@markstarkman.com", first_name: "Mark", last_name: "Starkman",
               password: IO.console.getpass("Password: "), admin: true)
  ```

  `getpass` reads the password without echoing it, so it isn't saved in the console's history. It must be at least 12 characters, with an uppercase letter, a lowercase letter, a special character and at least 2 digits. If `IO.console` is `nil` (the terminal has no TTY), create the user with `password: SecureRandom.hex(16) + "aA1!2"` instead, then set your real password through "Forgot password" on the sign-in page.
- [ ] Once the SMTP credentials PR from step 4 has deployed, sign in, invite another address you own, and confirm the email arrives with a link on the app's domain.
- [ ] Back up the volume, because a volume is not a backup. Add the S3 storage from step 1 in Coolify, then open the app's **Backups** page and, under **Storage backups**, add a schedule for the `/rails/storage` volume. For **Frequency**, use a cron expression for a quiet hour, such as `0 4 * * *` (daily at 04:00 server time), and enable **S3** for that storage. Set **Archive behavior** to **Stop containers during archive**. Copying SQLite files while the app writes to them can give a broken copy. The app is down while it stops, archives and boots again (under a minute for a database this size), so expect the health-check and uptime alerts below to fire around that time, or give them a grace period. A local backup alone doesn't survive losing the server. `production.sqlite3` holds the real data; the cache, queue and cable files can be rebuilt.
- [ ] Prove the backups work by restoring one now, while there's no real data to lose. Run **Back up now** on the schedule and wait until it shows as successful and the app is back up. Then invite a test address, so there is a row the restore should remove. Then restore the backup:
  1. Stop the app in Coolify. Under the app's **Persistent Storage**, note the volume's name.
  2. Download the archive (from the schedule's **Executions**, or from S3) and copy it to the server (for example with `scp`). SSH in and `cd` to the folder that holds it. Run `tar tzf <archive>` and check that `production.sqlite3` and the other files are at the top level. If they sit inside a folder, add `--strip-components=<depth>` to the `tar xzf` below.
  3. Move the live database files (with their `-wal` and `-shm` files, so leftovers can't mix with the restored copy) into `pre-restore/` in the volume (it should be empty: an earlier restore's step 4 deletes it), extract the archive, and give the files back to uid 1000:

     ```sh
     docker run --rm -v <volume>:/volume -v "$PWD":/backup busybox sh -c \
       'mkdir -p /volume/pre-restore && mv /volume/production*.sqlite3* /volume/pre-restore/ &&
        tar xzf /backup/<archive> -C /volume && chown -R 1000:1000 /volume'
     ```

     If it prints an error, don't start the app: `db:prepare` would create an empty database and `/up` would still pass. Put the live files back with `docker run --rm -v <volume>:/volume busybox sh -c 'rm -f /volume/production*.sqlite3* && mv /volume/pre-restore/* /volume/'`, fix the problem, and try again.
  4. Start the app in Coolify. Check that `https://<app-domain>/up` returns 200, that you can sign in, and that the test invitation is gone from Manage users. Then delete the moved files: `docker run --rm -v <volume>:/volume busybox rm -rf /volume/pre-restore`.

  Use the same steps to recover from a lost server: set up Coolify and the app on a new one, deploy once so the volume exists, then restore. To undo a bad migration, first get code without it running (merge a revert PR, or use the app's **Rollback** in Coolify to run the previous image), because the container runs `db:prepare` on start and would apply the migration again to the restored files. Restoring loses whatever changed after the backup. Coolify has no restore button for storage backups.
- [ ] Optional, later: [Litestream](https://litestream.io) replicates `production.sqlite3` to S3 continuously, so a restore loses seconds of data instead of up to a day, and backups need no downtime. It's a new dependency, so ask for it as its own PR.
- [ ] Turn on Coolify's notifications for failed deploys and health checks. Add an outside uptime check on `https://<app-domain>/up`.

## Working with Claude Code

`CLAUDE.md` at the repo root, together with any `CLAUDE.md` files in subdirectories, holds guidance for Claude Code. When you change setup steps, commands, or conventions, update this README and the relevant `CLAUDE.md`.

`.mcp.json` configures the project's MCP servers, which Claude Code offers to enable the first time you open the repo:

- `ruby-ui` (`https://www.rubyui.com/mcp`): lets Claude browse and search [RubyUI](https://www.rubyui.com) components and their examples. No API key is needed. Its install and generator commands need the `ruby_ui` gem, which is not in the `Gemfile` yet. `.claude/settings.json` allows every tool on this server (`mcp__ruby-ui`), so Claude Code doesn't ask permission each time it calls one. They only read documentation.
