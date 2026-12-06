# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project state

Lantern is a personal budgeting tool for tracking spending and planning a budget. It is a freshly generated Rails 8.1 app (Ruby 4.0.10). The only model is `User` (`app/models/user.rb`), a local copy of each signed-in person's WorkOS profile. The routes are the `/up` health check, the public landing page at `/` (`LandingController#index`, rendering `app/views/landing/index.rb`, whose example budget is hard-coded sample data), sign-in and sign-out under `/auth/*` (`SessionsController`), the signed-in home page at `/home` (`HomeController#show`), the signed-in user's settings at `/settings` (`SettingsController`), and the admin page at `/admin` (`AdminController`, admins only, 404 for anyone else).

## Stack

- PostgreSQL 18 via `pg`. Production uses four databases (primary, cache, queue, cable), with their schemas in `db/cache_schema.rb`, `db/queue_schema.rb` and `db/cable_schema.rb`.
- Solid Cache, Solid Queue and Solid Cable, all database-backed. There is no Redis. Development runs jobs on Solid Queue too, in a second database (`lantern_development<suffix>_queue`, schema `db/queue_schema.rb`) worked by the `jobs` process in `Procfile.dev`. Tests use Rails' test adapter.
- Hotwire (Turbo + Stimulus) through importmap, so there is no Node or JS bundler. Pin JS packages with `bin/importmap pin <pkg>`.
- Tailwind via `tailwindcss-rails` (sources in `app/assets/tailwind`, output in `app/assets/builds`). Assets are served by Propshaft.
- UI components come from RubyUI (https://www.rubyui.com), built on Phlex (`phlex-rails`). Build every view and UI element from RubyUI components. See `app/components/CLAUDE.md` before adding or changing a component or Phlex view. The `ruby-ui` MCP server in `.mcp.json` documents each component's API.
- Images: Active Storage variants use libvips only (`image_processing` + `ruby-vips`, `config.active_storage.variant_processor = :vips`). Don't add `mini_magick`. libvips comes from the `Dockerfile` (production), `.github/workflows/ci.yml` (CI: `ruby-vips` loads libvips at boot, so every job that boots Rails must install it; `scan_js`, `test` and `system-test` do), and `bin/setup` (local: it checks that libvips loads and runs `brew install vips` on macOS if not). `test/config/image_processing_test.rb` fails if any of these is missing.
- Sign-in: WorkOS AuthKit through the `workos` gem, sign-in and sign-out only. The session is a WorkOS sealed session in the `wos_session` cookie. `current_user` is the `User` whose `workos_id` matches the session's WorkOS user, created from the session's profile on first sign-in (`User.for_workos_profile`). Sign-in creates the row but never updates an existing one. `users.admin` is set only from the Rails console. **Users' email and names must stay in sync with WorkOS:** change them only through `User#update_profile` (the settings page), which saves locally and queues `PushUserToWorkosJob` to send the change to WorkOS. Never write them to WorkOS from a request. The other direction is the admin page's "Sync WorkOS" button, which queues `PullUsersFromWorkosJob` to copy every local user's email and names from WorkOS. Only `lib/auth/` calls WorkOS: `Lantern::Auth::Authkit` (sign-in and sign-out) and `Lantern::Auth::WorkosUsers` (reading and updating WorkOS user profiles). and `app/controllers/concerns/authentication.rb` provides `current_user`, `signed_in?` and `require_sign_in`. A controller for signed-in pages inherits `AuthenticatedController`; any other controller inherits `ApplicationController` and is public. Settings are `WORKOS_API_KEY`, `WORKOS_CLIENT_ID` and `WORKOS_COOKIE_PASSWORD` in `.env`. The redirect, sign-out and initiate-login URLs are registered on the "Lantern" AuthKit application in WorkOS, so changing a path under `/auth/*` or `/` means changing it there too. See "Sign-in with WorkOS" in `README.md`.
- **The sign-in page is styled in WorkOS, not in this repo.** When you change Lantern's colors, theme, corner radius, font, name or logo (`app/assets/tailwind/application.css`, `public/icon.*`), update the WorkOS branding to match in the same piece of work. The steps and the current values are under "Styling" in `app/components/CLAUDE.md`.
- Tests are always written with Minitest (Rails' default test framework) and fixtures, never RSpec or any other framework. See `test/CLAUDE.md` for test conventions.

## Workflow: worktree → PR → link

Every piece of work goes through a pull request that the user reviews and merges. Never commit directly to `main`, and never merge a PR yourself.

1. **Work in a git worktree, not the main checkout.** Use the EnterWorktree tool if you have it. Otherwise run `git worktree add .claude/worktrees/<branch> -b <branch> <base>`, where `<base>` is `main`, or the parent PR's branch when stacking (see "Prefer PR stacks"). Name branches `issue-<number>-<short-slug>` when there's a GitHub issue, and `<short-slug>` otherwise. Then, inside the new worktree, run `bin/setup-env && bin/rails db:prepare` to write its `.env` and create its databases.
2. **Database and server in a worktree:** just run `bin/dev`, in the worktree as in the main checkout. It runs `bin/setup-env`, which writes the checkout's `.env` (gitignored) if it's missing: `PORT` (3000 in the main checkout, 3001-3999 in a worktree, see `lib/dev/port.rb`) and `PGDATA` (always the main checkout's `tmp/postgres`, so every checkout shares one Postgres server). It starts that server if needed and runs `bin/rails db:prepare` for the worktree's own databases (`lantern_development_<hash>`, `lantern_test_<hash>`, see `lib/database/suffix.rb`). foreman and mise both load `.env`, so `mise run db:start`/`db:stop` act on the shared server from any checkout. Never run `initdb` by hand.
3. **Finish the work**, including the checks in "Before you call work done or commit" and the doc updates in "Keeping docs current".
4. **Push the branch and open a PR** with `gh pr create --base <base>`. The description must include:
   - **Summary:** what changed and why.
   - **Assumptions and options:** every decision you made on the user's behalf (see below), what you chose, and the alternatives they can ask for instead.
   - **Verification:** which checks you ran and their results.
   - **Docs:** which docs you updated, or that none needed it.
5. **End by giving the user the PR URL.**

### Prefer PR stacks

Keep every PR small enough to review in a few minutes: one concern per PR. When a task has more than one concern (a fix plus a follow-up feature, a refactor plus the change that needs it, a code change plus an unrelated docs change), split it into a stack of PRs instead of one large PR.

- **Build the stack:** branch each PR from the one below it (`git worktree add .claude/worktrees/<child> -b <child> <parent-branch>`) and open it with `gh pr create --base <parent-branch>`, so its diff shows only its own change. The bottom PR targets `main`.
- **Say it's stacked:** start the description with `> **Stacked on #<parent>.** Review and merge #<parent> first.` In your final message, list every PR URL in merge order, bottom first.
- **Keep each PR passing on its own:** run the checks in "Before you call work done or commit" in every branch of the stack, not only the top one.
- **Don't rewrite pushed branches.** Never force-push or rebase a branch that's already pushed. To bring in changes from `main` or a parent branch, merge it in (`git merge <parent-branch>`) and push normally. Rebase only a branch that hasn't been pushed yet.
- **After a parent merges:** GitHub retargets the child PR to `main` if the parent's branch was deleted on merge. If it wasn't, run `gh pr edit <child> --base main`. Then merge `main` into the child branch if it conflicts.
- A single small change doesn't need a stack. Open one PR against `main`.

### Responding to PR review comments

Read every comment with `gh pr view <n> --comments` and the inline ones with `gh api repos/{owner}/{repo}/pulls/<n>/comments`. Make the changes in the PR's worktree and run the checks again. Push to the same branch, and update the PR description if its summary or assumptions changed. Then reply on the PR to each comment you acted on: an inline comment gets a reply in its thread (`gh api repos/{owner}/{repo}/pulls/<n>/comments/<id>/replies -f body=...`), and a general comment gets `gh pr comment <n> --body ...`. Each reply says what you changed, the commit, any assumptions, and the user's options. Also tell the user in the conversation, with the PR URL.

### Ask as few questions as possible

Don't stop to ask about anything you can reasonably decide yourself, such as naming, structure, small UX details, or which of two workable approaches to use. Make the call, keep going, and record it under "Assumptions and options" in the PR so the user can redirect it in review.

Only ask before proceeding when a wrong guess would be expensive or hard to undo: deleting or migrating existing data, adding a dependency (see below), changing money calculations in a way that alters existing totals, or a requirement that is ambiguous enough that either reading means a different feature. When you do ask, use the AskUserQuestion tool and put all your questions in one call.

## Where code goes: domain in `app/`, infrastructure in `lib/`

- Domain code (budgets, transactions, anything the user sees as a feature) goes in `app/` and follows normal Rails conventions.
- Infrastructure code (database setup, environment detection, plumbing for outside services, dev and ops helpers) always goes in `lib/<area>/<name>.rb`, namespaced under `Lantern`. Use nested `module` and `class` blocks, not the compact `Lantern::Database::Suffix` form:

  ```ruby
  # lib/database/suffix.rb
  module Lantern
    module Database
      class Suffix
  ```

- `lib/` is the root of the `Lantern` namespace (`config/application.rb`), so don't create a `lib/lantern/` directory. See `lib/CLAUDE.md` for details.

## Dependencies: write it yourself first

Default to writing the code yourself with Ruby, Rails, and the gems already in the `Gemfile`. Don't add a gem, JS package (`bin/importmap pin`), or other dependency, and don't recommend one, unless the user asks for it or you've asked and gotten permission first. When you ask, say what the dependency would replace and roughly how much code it saves.

## Commands

```sh
bin/setup                 # install gems, db:prepare, then start bin/dev (--skip-server to skip, --reset to reset the db)
bin/setup-env             # write this checkout's .env (PORT, PGDATA, plus WORKOS_* copied from the main checkout) if missing; run after `git worktree add`
bin/dev                   # foreman with Procfile.dev: rails server, tailwindcss:watch, bin/jobs (Solid Queue), Postgres; any checkout (settings in .env)
bin/rails g ruby_ui:component Card Badge   # copy RubyUI components into app/components/ruby_ui
bin/ci                    # local CI pipeline (config/ci.rb): setup, rubocop, audits, brakeman, tests, seeds; no system tests

bin/rails test                                   # unit/integration tests (excludes system tests)
bin/rails test test/models/foo_test.rb           # one file
bin/rails test test/models/foo_test.rb:12        # one test, by line number
bin/rails test:system                            # system tests (headless Chrome)

bin/rubocop               # lint (rubocop-rails-omakase; -a to autocorrect)
bin/brakeman --no-pager   # security static analysis
bin/bundler-audit         # gem CVE audit
bin/importmap audit       # JS dependency audit
```

## Local database

Ruby and Postgres are managed by mise (`mise.toml`), which sets `PGDATA` to `tmp/postgres` and then loads the checkout's `.env` (written by `bin/setup-env`, see the workflow above), whose `PGDATA` is the main checkout's `tmp/postgres`. Postgres runs from the main checkout's `tmp/postgres` with trust auth for `$USER`. Start it with `bin/dev`, or on its own with `mise run db:start` (stop it with `mise run db:stop`). Every test and `bin/rails db:*` command needs it running. Check with `pgrep -fl "postgres -D"`.

- **Per-checkout database names:** set in `lib/database/suffix.rb` (`Lantern::Database::Suffix`). The main checkout uses `lantern_development`/`lantern_test`. A git worktree appends `_` plus the first 8 hex characters of the SHA-256 of its directory name (e.g. `lantern_test_3f2a9c1e`). `LANTERN_DB_SUFFIX` replaces the directory name as the value that gets hashed, and setting it empty turns the suffix off. To see which database a checkout uses, run `bin/rails runner 'puts ActiveRecord::Base.connection_db_config.database'`.
- **Cleanup:** stopping Postgres (Ctrl-C on `bin/dev`, via `bin/db-server`, or `mise run db:stop`) runs `bin/db-cleanup`. It drops every `lantern_development_*`, `lantern_test_*` and `lantern_test-<n>` database that has no open connections, and keeps the main checkout's `lantern_development`, `lantern_development_queue` and `lantern_test`.

## Before you call work done or commit

Run each of these and confirm it passes. Don't commit if any of them fails, and report the failure output instead of describing the work as finished.

1. `bin/rubocop`: no offenses.
2. `bin/rails test`: 0 failures, 0 errors.
3. `bin/rails test:system`, if the change touches anything a user sees (views, layouts, Stimulus controllers, Tailwind/CSS, routes, or controller responses).
4. `bin/brakeman --no-pager` and `bin/bundler-audit`, if the change touches controllers, params handling, SQL, or the Gemfile.

`bin/ci` runs 1, 2 and 4 together but leaves out 3.

## Keeping docs current

When a change is material, update every affected doc in the same commit as the code. Material means a new model or domain concept, a new service or dependency, a new or changed command or setup step, a new convention, or a change to how something already documented works.

Before committing a material change, check each of these and update the ones it affects:

- `README.md`: for a new human developer. Covers what the app does, how to set it up, run it, and test it.
- Root `CLAUDE.md`: commands, repo-wide conventions, and anything non-obvious that you would otherwise have to rediscover by reading several files.
- Nested `CLAUDE.md` files (e.g. `test/CLAUDE.md`) in the directories you changed.
- Files in `docs/` that describe the area you changed.
- Code comments that describe the behavior you changed.

Keep them all accurate. Delete statements that are no longer true instead of adding to them. In your summary of the work, say which docs you updated, or that none needed it.

## Where Claude guidance lives

- This root `CLAUDE.md` is always loaded, so keep it short. Only put things here that apply to the whole repo.
- A `CLAUDE.md` inside a code directory (e.g. `test/CLAUDE.md`, later `app/models/CLAUDE.md`) loads automatically when you work with files in that directory. Put area-specific conventions there, next to the code. Create one when an area builds up conventions that aren't obvious from the code, not before.
- `docs/` is for longer reference material that both humans and Claude read, such as a domain model overview or architecture decisions. Point to it from a CLAUDE.md by its plain path (`see docs/domain.md`), not an `@` import, so it is read only when relevant rather than on every session.
- `.claude/` holds Claude Code config (settings, skills). Don't use it for project knowledge.

Write every CLAUDE.md as direct, specific instructions with exact commands and paths, so smaller models can follow them without inferring anything.
