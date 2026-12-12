# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project state

Lantern is a personal budgeting tool for tracking spending and planning a budget. It is a freshly generated Rails 8.1 app (Ruby 4.0.10). The models are `User`, `Session` and `Current` (authentication), plus `Budget`, `BudgetMembership` and `BudgetRequest`. A `Budget` has a name and is shared by one or more users: each user's access is a `BudgetMembership` (`budget.memberships`, `user.budget_memberships`, `user.budgets`) with an `access_level` of `normal` or `admin` (default `normal`). That per-budget admin level is separate from the app-wide `User#admin`. A budget must be created with at least one membership (build it with `budget.memberships.build(user:, access_level: :admin)` before saving). A budget keeps at least one admin: `BudgetMembership` refuses to demote or destroy a budget's last admin membership, except when a user or the whole budget is removed (`destroyed_by_association`), which can leave a budget with no admin (Manage budgets flags it). Removing a user removes their memberships but not their budgets. A budget has many requests (`budget.requests`), each for one month (`month`, a date always on the 1st), with a title, an Action Text `description`, `amount_cents` (integer cents; `amount`/`amount=` convert dollars, and money is never a float) and a `completed` flag, plus a `requested_by` user who must be a member of the budget (checked on create and whenever the budget or requester changes) and is cleared if that user is removed. The Action Text and Active Storage tables are installed, and the `lexxy` gem is the editor for a request's description (`<lexxy-editor>` in the request form, pinned in importmap with its stylesheet). Lexxy widens Action Text's sanitizer allow-list at boot (`embed`, `table`, the `style` attribute and more), so a `description` is shown only as plain text (`description.to_plain_text`) until that allow-list is narrowed and reviewed. Users have a first and last name, required only in the `:profile` validation context (Settings, accepting an invitation), so password resets still work for users without one. Each user also has a `theme` (`light`, `dark` or `system`, default `system`), set in Settings and applied as a class on `<body>`. The routes are the `/up` health check, the public landing page at `/` (`LandingController#index`, rendering `app/views/landing/index.rb`, whose example budget is hard-coded sample data), sign-in at `/session` and password reset at `/passwords`, and invitations at `/invitations/:token/edit` (enter a name and set a password from an emailed link, no sign-in needed), the admin-only Manage users page at `/admin/users` (`Admin::UsersController`: list, edit and remove users; its invite form posts to `/admin/invitations`, and `Admin::BaseController` returns 404 to non-admins), the admin-only Manage budgets page at `/admin/budgets` (`Admin::BudgetsController`: list budgets with member counts and a "No admin" badge, create one with a first member who becomes its admin, and rename it at `/admin/budgets/:id/edit`, where `Admin::Budgets::MembershipsController` adds people, switches them between member and admin, and removes them), the dashboard at `/dashboard` (`DashboardsController#show`, a singular `resource :dashboard`: a tile for each of the signed-in user's budgets, sorted by name ignoring case (`Budget.ordered_by_name`), with an "Admin" badge where they're a budget admin, or a "No budgets yet" empty state, with a "Create a budget" link for app admins), a budget's page at `/budgets/:id` (`BudgetsController#show`: a Requests tile with this month's count and total; it finds the budget through `Current.user.budgets`, so non-members get a 404), the budget's requests page at `/budgets/:id/requests` (`Budgets::RequestsController`: index, new, create, edit, update, destroy; one month at a time from an eight-month window, the 6 months before the current month through the next, chosen with `?month=YYYY-MM`, with a `requested_by` member filter, a month total and an empty state; any member of the budget can add, edit and delete any of its requests, and mark one complete or not complete from the list with a round toggle at the start of its row (`POST`/`DELETE /budgets/:budget_id/requests/:request_id/completion`, `Budgets::Requests::CompletionsController`, which keeps the month and `requested_by` filter), and non-members get a 404; `requested_by` is always the signed-in user on create and is never permitted in params; dates and months follow US Eastern time, so use `Date.current`), and the signed-in user's settings at `/settings/edit` (`SettingsController`, a singular `resource :settings`). `SignedInController#require_name` sends any signed-in user without a first and last name to Settings first (admin pages check admin first, so non-admins get the 404). Every list shows an empty state (`Components::EmptyState`) when it has nothing in it; add one with every new list (see "Empty states" in `app/components/CLAUDE.md`). Signed-in pages use a full-height sidebar (`Components::AppSidebar`) with Dashboard at the top and a menu under the user's name for Settings, Manage users and Manage budgets (admins) and Sign out, and show flash messages as RubyUI toasts (public pages keep inline alerts).

## Authentication

Every controller requires sign-in (the `Authentication` concern, included in `ApplicationController`) unless it calls `allow_unauthenticated_access`. Controllers for signed-in pages inherit `SignedInController`, which uses the App layout. There is no sign-up, and none should be added: the app is invite-only. Sign-in accepts only active users (`User.active`): invited users must accept their invitation first. `User#admin` is set only from the console (`bin/rails runner`) and must never be permitted in params.

## Stack

- SQLite via `sqlite3`, in every environment. The database files live in `storage/` (git ignores them). Production uses four databases (primary, cache, queue, cable), `storage/production*.sqlite3`, with their schemas in `db/cache_schema.rb`, `db/queue_schema.rb` and `db/cable_schema.rb`. Production runs as one container with a persistent volume at `/rails/storage` (see "Deployment" in `README.md`). SQLite sorts NULLs first in ascending order: when the order of NULLs matters, say so with Arel (`arel_table[:col].asc.nulls_last`).
- Solid Cache, Solid Queue and Solid Cable, all database-backed. There is no Redis.
- Development email goes to Mailpit (started by `bin/dev`, `Procfile.dev`): SMTP on 127.0.0.1:1025, inbox at http://localhost:8025. Tests use the `:test` delivery method. Production email goes through Resend's HTTP API with the `resend` gem (`delivery_method = :resend` in `config/environments/production.rb`), with the API key as `resend.api_key` in the production credentials (`config/credentials/production.yml.enc`, edited with `just credentials-production-edit`), set in `config/initializers/resend.rb`.
- Time zone: US Eastern (`config.time_zone = "Eastern Time (US & Canada)"`). Use `Date.current` and `Time.current` for "today", never `Date.today`.
- Hotwire (Turbo + Stimulus) through importmap, so there is no Node or JS bundler. Pin JS packages with `bin/importmap pin <pkg>`.
- Tailwind via `tailwindcss-rails` (sources in `app/assets/tailwind`, output in `app/assets/builds`). Assets are served by Propshaft.
- UI components come from RubyUI (https://www.rubyui.com), built on Phlex (`phlex-rails`). Build every view and UI element from RubyUI components. See `app/components/CLAUDE.md` before adding or changing a component or Phlex view. The `ruby-ui` MCP server in `.mcp.json` documents each component's API.
- Icons: `phlex-icons`, Lucide pack by default (`Lucide::House(class: "size-4")`; see `app/components/CLAUDE.md`).
- Images: Active Storage variants use libvips only (`image_processing` + `ruby-vips`, `config.active_storage.variant_processor = :vips`). Don't add `mini_magick`. libvips comes from the `Dockerfile` (production), `.github/workflows/ci.yml` (CI: `ruby-vips` loads libvips at boot, so every job that boots Rails must install it; `scan_js`, `test` and `system-test` do), and `bin/setup` (local: it checks that libvips loads and runs `brew install vips` on macOS if not). `test/config/image_processing_test.rb` fails if any of these is missing.
- Credentials: production reads only `config/credentials/production.yml.enc` once it exists; its key is in 1Password and Coolify's `RAILS_MASTER_KEY`, never on disk. Development and test use `config/credentials.yml.enc`. Never commit a `.key` file.
- Tests are always written with Minitest (Rails' default test framework) and fixtures, never RSpec or any other framework. See `test/CLAUDE.md` for test conventions.

## Workflow: branch → PR → link

Every piece of work goes through a pull request that the user reviews and merges. Never commit directly to `main`, and never merge a PR yourself.

1. **Work on a branch in the main checkout.** Don't use git worktrees. Run `git switch -c <branch> <base>`, where `<base>` is `main`, or the parent PR's branch when stacking (see "Prefer PR stacks"). Name branches `issue-<number>-<short-slug>` when there's a GitHub issue, and `<short-slug>` otherwise. If the working tree has uncommitted changes that aren't yours, stop and ask before switching branches.
2. **For UI work, get the design approved first.** Before you write any code that will be committed, show the user the design and wait for their approval (see "Design approval for UI changes").
3. **Finish the work**, including the checks in "Before you call work done or commit" and the doc updates in "Keeping docs current".
4. **Run the review panel before you push.** Invoke the `review-panel` skill (`/review-panel`) on the PR: its title, description and diff, saved to a file. Use the `builder` lens for code built from a plan or issue, the `pull-request` lens for other code PRs, and the `document` lens for design-doc PRs and other docs-only PRs. The panel is three Opus reviewers (nit-picker, devil's advocate, principal engineer). With the `builder` and `pull-request` lenses it adds a fourth, a Rails expert, because this is a Rails app. Nothing is pushed or opened until every reviewer on the panel approves in the same round. Fix or rebut every blocking item. Put a one-line panel note (rounds taken, any dissent you accepted) under **Verification**. Run it again after changes made in response to PR review comments, before pushing them. This is in addition to any per-task reviews while coding. The panel is a user-level skill (`~/.claude/skills/review-panel`), not part of this repo: if it isn't available in your session, stop and tell the user rather than skipping it. If the panel reaches its round cap without consensus, stop and ask the user, listing each unresolved item.
5. **Push the branch and open a PR** with `gh pr create --base <base>`. The description must include:
   - **Summary:** what changed and why.
   - **Assumptions and options:** every decision you made on the user's behalf (see below), what you chose, and the alternatives they can ask for instead.
   - **Verification:** which checks you ran and their results.
   - **Docs:** which docs you updated, or that none needed it.
   - **Screenshots:** required for UI work (see "Screenshots for UI changes"). Never open or update a UI PR without them.
6. **End by giving the user the PR URL.**

### Design approval for UI changes

For UI work (as defined in "Screenshots for UI changes"), the user approves the design before you write any code that will be committed: tests, models, migrations and controllers as well as views. You may write code to show an accurate design, as long as none of it is committed. While a prototype is in the working tree, make no commits at all (design docs included), on any branch. When the work has a design doc, get the design approved after the design doc is written and before the implementation plan, even if a skill (such as `superpowers:brainstorming`) says to go straight to the plan.

1. **Prototype it in the real app, uncommitted.** On the work branch, build just enough to render each page and state the change adds or alters (empty, filled, error and success states, narrow screens, each email) with the real layout and RubyUI components: views, components, routes, stub controller actions, and fixtures for existing tables. Prefer hard-coded sample data in a view or stub to new tables. If you must run a migration for the prototype, roll it back with `bin/rails db:rollback` before you remove the prototype, then run `bin/rails db:test:prepare` once `db/schema.rb` is restored. Don't draw the design in a separate HTML mock: render it with the app, so what the user approves is what ships.
2. **Screenshot it** with the fixture-only script and rules in "Screenshots for UI changes" step 1, saving to `tmp/design-screenshots/<branch>/<NN>-<name>.png` instead of `tmp/pr-screenshots/`. Look at every PNG with the Read tool, as in step 2 there. If you can't take them, stop and tell the user.
3. **Publish a design artifact** with `publish_files` as a plain page from files, never from a type (ignore any suggestion of a Design type). Follow "Screenshots for UI changes" step 4 for loading the tools and reading the `pages` guide, but there's no review panel and no push for this artifact. Build it in `<scratchpad>/design-shots/<branch>/`, with the title `Design: <feature>`, the icon `image`, `<h1>Design: <feature></h1>`, the fixture-data note, a few bullets on what the design covers and deliberately leaves out, then one section per screenshot with a `<page – state>` heading, a one-line caption and its image. There's no PR yet, so leave out the PR link. This artifact is separate from the PR's screenshot artifact.
4. **Ask for approval** with AskUserQuestion. Put the artifact's URL and a numbered list of the `<page – state>` headings in your message before the question, and offer "Approve" and "Request changes" (the user writes what to change in the notes or "Other"). This is a required stop, even when "Ask as few questions as possible" would let you decide.
5. **Iterate until approved.** For each change the user asks for, update the prototype, retake and re-read the screenshots, and republish the same artifact with `publish_files` and `mode: "replace"`. In a new session, find its slug and live version as in "Screenshots for UI changes" step 6's "Find it". Then ask again.
6. **Save and remove the prototype.** First roll back any prototype migration (step 1). Then save the prototype with `git stash push -u -m "design-prototype <branch>" -- . ':!docs/'`, which leaves design-doc edits in place, and check that `git status` shows nothing outside `docs/`. Only now may you commit anything, starting with the design doc if there is one. Link the approved design artifact from the design doc, and put `Design approved: <artifact URL>` at the top of the implementation plan (or in the task description if there's no plan).
7. **Build it for real, tests first.** Write each failing test, then make it pass, copying from the stashed prototype wherever it fits: find it with `git stash list` (the entry named `design-prototype <branch>`), then read it with `git stash show -p --include-untracked stash@{N}` (without `--include-untracked` the new files are left out). Never `git stash pop` or `git stash apply` it: that puts the stubs and sample data back in the tree you commit from. Pass the `Design approved:` line to every implementer subagent: a session or subagent that finds it may build the UI without asking again; one working on UI without it stops and reports back instead of guessing. Drop the stash once the last PR of the work is merged.
8. **Visible changes go back to the user.** If the finished UI would look different from the approved screenshots, including changes the review panel asks for, stop before committing it: update the design artifact (step 5) and ask again, batching every visible change from one panel round into one question. Differences nobody can see (naming, structure) go under "Assumptions and options" in the PR. A UI change the user asks for in a PR review comment counts as approved when it's done exactly as asked. The PR still needs its own screenshot artifact of the finished build.

### Screenshots for UI changes

UI work is any change to what a user sees: Phlex views and components, layouts, mailer views, Stimulus controllers, Tailwind/CSS, routes, or a controller change that alters a rendered page, redirect or flash. Every PR with UI work ALWAYS includes a screenshot of each page and state it adds or changes (empty, filled, error and success states, and each email), so the user can review the UI from the PR's screenshot artifact. If you can't take them (Chrome fails, a page won't render), stop and tell the user. Don't open or update the PR without them.

The screenshots go in a claude.ai artifact, one per PR: a page that shows each screenshot under a `<page – state>` heading. The PR description links to the artifact, and the artifact links back to the PR. Don't embed images in the PR description or upload them to GitHub.

**Fixture data only.** The user can share the artifact with others, and the PR that links to it is public. Take screenshots only through the test script below, which uses test fixtures. Never take them from the development database, a real account, or a real email address.

1. **Take them** with a throwaway Capybara script at `tmp/pr_screenshots_test.rb` (git ignores `tmp/`, so it's never committed). Its first line is `require "application_system_test_case"`, because a file outside `test/` doesn't load it on its own. It subclasses `ApplicationSystemTestCase` (headless Chrome, 1400x1400, fixtures loaded). For pages that need sign-in, sign in through the sign-in form as a fixture user first. It visits each page and calls `page.save_screenshot(Rails.root.join("tmp/pr-screenshots/<branch>/<NN>-<name>.png").to_s)`. Don't pass `full: true`: `full:` isn't a Selenium option, and Capybara hands it to Selenium's `save_screenshot`, which raises `ArgumentError` (unknown keyword). For a page taller than 1400px, call `page.current_window.resize_to(1400, <height>)` before the screenshot. Run it with `bin/rails test tmp/pr_screenshots_test.rb`. For an email:
   - Render its HTML: `mail = SomeMailer.some_email(record)`, then `html = (mail.html_part || mail).body.to_s`.
   - Visit any page, replace it with `page.execute_script("document.open(); document.write(arguments[0]); document.close();", html)`, then save the screenshot.

   To get images that show the real page:
   - **Pin light or dark mode.** Headless Chrome follows the host computer's dark mode, so the same script gives different images on different machines. In `setup`, call `page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-color-scheme", value: "light" } ])`; use `"dark"` for a dark-mode state. Clear it in `teardown` with `features: []`, or later tests in the same browser inherit it.
   - **Wait for each page before saving.** After signing in through the form, wait for it to finish (`assert_no_current_path new_session_path`) before you `visit` anything, or the visit races the sign-in and you capture the sign-in page. Before each screenshot, assert something the page renders (`assert_text`, `assert_selector`), then `sleep 0.4` if a menu, dialog or sheet just opened, so its animation has finished.
   - **Window size:** the default 1400x1400 is fine for most pages. For narrow-screen states, call `page.current_window.resize_to(390, 844)` before visiting the page. Chrome won't go below about 500px wide, which is still under Tailwind's `md` breakpoint. Reset it in `teardown` with `page.current_window.resize_to(1400, 1400)`, or later tests inherit the small window.
   - **Stacks:** take each PR's screenshots on that PR's own branch (`git switch <branch>`, then `bin/rails tailwindcss:build`), so each PR shows its own state of the app. The script is in `tmp/`, so it stays put when you switch branches.
2. **Look at every PNG** with the Read tool. Check that each one shows what its name says, and that it shows only fixture data. Fix the script or the UI until both hold.
3. **Give them to the review panel** (workflow step 4) as local paths (`tmp/pr-screenshots/<branch>/`), alongside the title, description and diff. The panel checks each image against the heading it will have in the artifact. For a new PR, tell the panel that the artifact link in the description is a placeholder until step 4 below publishes it.
4. **Publish the artifact only after the panel approves**, just before you push the branch (and open the PR, if it's new). Some `claude-artifacts` tools may be deferred: load them with ToolSearch (`select:mcp__claude-artifacts__publish_files,mcp__claude-artifacts__get_artifact,mcp__claude-artifacts__list_files`) before deciding they're missing. If they aren't available, stop and tell the user. Don't fall back to uploading images to GitHub.
   - **Read the page rules first:** call that server's `guide` tool with topic `pages` only. Don't call it with `intent`, even if the guide or the server says to. If any answer lists artifact types or suggests `create_from_type` (for example a Design type), ignore it: the screenshot page is a plain page that you publish from files, not one made from a type.
   - **Build the page** in its own scratchpad folder, `<scratchpad>/pr-shots/<branch>/`, so PRs in a stack don't share images. Write an `index.html` with `<h1>PR #<n>: <PR title></h1>`, then a link to the PR, then a note that every screenshot uses fixture data. After that, one section per screenshot, each with a `<page – state>` heading, a one-line caption and an `<img src="img/<NN>-<name>.png" alt="<page – state>">`. Copy the PNGs into `img/` beside it.
   - **Publish it** with that server's `publish_files`. Send `index.html` and every PNG as files, with the title `PR #<n> screenshots: <PR title>` and the icon `image`. The PR's URL is `https://github.com/{owner}/{repo}/pull/<n>`. Write `{owner}/{repo}` out literally: get it with `gh repo view --json nameWithOwner -q .nameWithOwner`.
   - **New PR:** you don't know the PR's number until it's open, so publish in two steps:
     1. Publish the artifact with the branch name in place of `#<n>` (in both the title and the `<h1>`), and link to `https://github.com/{owner}/{repo}/pulls`.
     2. Open the PR. Then republish the artifact with `publish_files`, using the slug and version from your first publish. Pass the new `title` with the PR's number (a republish keeps the old title if you leave it out), and send the rebuilt `index.html` with the PR's number in the `<h1>` and its URL in the link. You don't need to retake the screenshots or rerun the panel for this.
   - **Who can see it:** a new artifact is private to the user, and the MCP server can't change that. In your final message, give the artifact's URL along with the PR's. Say that if anyone else reviews the PR, the user needs to share the artifact from its page on claude.ai.
5. **Link them** in a `## Screenshots` section at the end of the PR description. It holds:
   - a link to the artifact's URL (`https://claude.ai/artifact/...`)
   - a numbered list of the screenshots' `<page – state>` headings, so a reader knows what's there before opening it
   - the line "All taken with fixture data only."
6. **Keep them current.** After any change that affects the UI, including changes made for review comments, re-run the script and check the PNGs again. The panel reviews them before you push. Then republish the same artifact so the PR's link never changes:
   - **Find it.** Pass the artifact link from the PR's `## Screenshots` section to that server's `get_artifact`. It returns the slug, the live version and the `read` value. The ID in the link is not the slug. Call `list_files` with the slug before you publish, unless this conversation (not a summary of it) already has a `publish_files` call on this artifact.
   - **Republish.** Call `publish_files` with the slug, `base_version` set to the live version, and `mode: "replace"`, so screenshots you dropped are removed. Send `index.html` and every PNG again. If the scratchpad folder is gone (a new session), rebuild it as in step 4's "Build the page". If `read` isn't `owner` (the user shared it), also pass `shared_live` with that value, and tell the user that people they shared it with may keep seeing the old version until the user moves the shared version forward from the artifact's share menu.
   - **Old PRs:** if the PR has no artifact yet (its images are on the old `pr-screenshots` branch), create one as in step 4. Then replace the embedded images in the description with the `## Screenshots` section from step 5.
   - Update the list in the PR description if you added or removed screenshots.

### Prefer PR stacks

Keep every PR small enough to review in a few minutes: one concern per PR. When a task has more than one concern (a fix plus a follow-up feature, a refactor plus the change that needs it, a code change plus an unrelated docs change), split it into a stack of PRs instead of one large PR.

- **Designs go first:** when the work has a design doc or implementation plan (e.g. `docs/superpowers/specs/*.md` and `docs/superpowers/plans/*.md`), always put them alone in the bottom PR of the stack, targeting `main`, so the user can review and merge the design before any code. Every code PR stacks on top of it. Never include design docs in a code PR. This holds even for a single small change: if it has a design doc, it's a stack of two. If execution changes a decision in the design or plan, update the docs in the bottom PR before it merges (or in a follow-up docs PR once it has).
- **Build the stack:** branch each PR from the one below it (`git switch -c <child> <parent-branch>`) and open it with `gh pr create --base <parent-branch>`, so its diff shows only its own change. The bottom PR targets `main`.
- **Say it's stacked:** start the description with `> **Stacked on #<parent>.** Review and merge #<parent> first.` In your final message, list every PR URL in merge order, bottom first.
- **Keep each PR passing on its own:** run the checks in "Before you call work done or commit" in every branch of the stack, not only the top one.
- **Don't rewrite pushed branches.** Never force-push or rebase a branch that's already pushed. To bring in changes from `main` or a parent branch, merge it in (`git merge <parent-branch>`) and push normally. Rebase only a branch that hasn't been pushed yet.
- **After a parent merges:** GitHub retargets the child PR to `main` if the parent's branch was deleted on merge. If it wasn't, run `gh pr edit <child> --base main`. Then merge `main` into the child branch if it conflicts.
- A single small change doesn't need a stack, unless it has a design doc (see "Designs go first"). Open one PR against `main`.

### Responding to PR review comments

Read every comment with `gh pr view <n> --comments` and the inline ones with `gh api repos/{owner}/{repo}/pulls/<n>/comments`. Check out the PR's branch (`git switch <branch>`), make the changes, and run the checks again. If the changes affect the UI, retake the screenshots and republish the PR's screenshot artifact (see "Screenshots for UI changes"). Run the review panel on the updated PR before pushing (see step 4 of the workflow). Push to the same branch, and update the PR description if its summary or assumptions changed. Then reply on the PR to each comment you acted on: an inline comment gets a reply in its thread (`gh api repos/{owner}/{repo}/pulls/<n>/comments/<id>/replies -f body=...`), and a general comment gets `gh pr comment <n> --body ...`. Each reply says what you changed, the commit, any assumptions, and the user's options. Also tell the user in the conversation, with the PR URL.

### Ask as few questions as possible

Don't stop to ask about anything you can reasonably decide yourself, such as naming, structure, small UX details, or which of two workable approaches to use. Make the call, keep going, and record it under "Assumptions and options" in the PR so the user can redirect it in review.

Only ask before proceeding when a wrong guess would be expensive or hard to undo: deleting or migrating existing data, adding a dependency (see below), changing money calculations in a way that alters existing totals, or a requirement that is ambiguous enough that either reading means a different feature. When you do ask, use the AskUserQuestion tool and put all your questions in one call. Design approval for UI work is always a required stop (see "Design approval for UI changes").

## Where code goes: domain in `app/`, infrastructure in `lib/`

- Domain code (budgets, transactions, anything the user sees as a feature) goes in `app/` and follows normal Rails conventions.
- Infrastructure code (database setup, environment detection, plumbing for outside services, dev and ops helpers) always goes in `lib/<area>/<name>.rb`, namespaced under `Lantern`. Use nested `module` and `class` blocks, not the compact `Lantern::BankImport::CsvReader` form:

  ```ruby
  # lib/bank_import/csv_reader.rb
  module Lantern
    module BankImport
      class CsvReader
  ```

- `lib/` is the root of the `Lantern` namespace (`config/application.rb`), so don't create a `lib/lantern/` directory. See `lib/CLAUDE.md` for details.

## Routes: RESTful only

Routes use only `resources`/`resource` with the seven standard actions. Never add custom member or collection actions or hand-written `get "x" => ...` paths (the only exceptions are `root` and the generated `/up` health check). List each resource's actions with `only:`; `test/routing/routes_test.rb` fails if a route points at an action its controller doesn't have. An extra action becomes a new nested resource with its own controller. If a route truly can't be expressed that way, don't add it on your own. Ask the user with AskUserQuestion first, and only when absolutely necessary: say which route you need and why no resource fits, and add it only if they agree. See `app/controllers/CLAUDE.md` before changing `config/routes.rb` or adding a controller action.

## Dependencies: write it yourself first

Default to writing the code yourself with Ruby, Rails, and the gems already in the `Gemfile`. Don't add a gem, JS package (`bin/importmap pin`), or other dependency, and don't recommend one, unless the user asks for it or you've asked and gotten permission first. When you ask, say what the dependency would replace and roughly how much code it saves.

## Commands

```sh
bin/setup                 # install gems, db:prepare, then start bin/dev (--skip-server to skip, --reset to reset the db)
bin/dev                   # foreman with Procfile.dev: rails server (port 3000), tailwindcss:watch, and Mailpit (SMTP :1025, inbox http://localhost:8025)
just                      # list the justfile's shortcuts (just d = bin/dev); add new ones as commented recipes
just credentials-production-edit  # edit production credentials (key from 1Password via op)
just credentials-production-view  # show production credentials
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

Ruby is managed by mise (`mise.toml`), which also loads `.env` if it exists (gitignored, for local settings). The databases are SQLite files, `storage/development.sqlite3` and `storage/test.sqlite3`, so there is no database server to start. Reset the development database with `bin/setup --reset --skip-server`.

## Before you call work done or commit

Run each of these and confirm it passes. Don't commit if any of them fails, and report the failure output instead of describing the work as finished.

1. `bin/rubocop`: no offenses.
2. `bin/rails test`: 0 failures, 0 errors.
3. `bin/rails test:system`, if the change is UI work (as defined in "Screenshots for UI changes").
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
