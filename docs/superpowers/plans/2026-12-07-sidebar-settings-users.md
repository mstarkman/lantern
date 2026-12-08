# Sidebar, Settings and Manage Users Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Run tasks in order: each builds on the one before it.

**Goal:** Every signed-in page gets a full-height RubyUI sidebar (Dashboard at the top; avatar and name at the bottom opening a menu with Settings, Manage users for admins, and Sign out). Users get required first and last names and a saved Light/Dark/System theme. Admins get a Manage users page.

**Architecture:**
- Names and theme are columns on `users`. Names are validated only in a `:profile` validation context, so password reset and invitations keep working for users who have no name yet.
- A `before_action` in `SignedInController` sends nameless users to Settings.
- The theme is a class on `<body>` (`light`/`dark`/`system`). A Tailwind custom variant handles `system` with `prefers-color-scheme`, so no JavaScript is involved.
- `Admin::UsersController` replaces the invitations index page.

**Tech Stack:** Rails 8.1.4.1, Ruby 4.0.10, PostgreSQL 18, phlex-rails 2.4, RubyUI components from the installed `ruby_ui` 1.6.0 gem, `phlex-icons` (new, Lucide default), `@floating-ui/dom` (new, pinned by the RubyUI generator), Tailwind v4, Minitest + fixtures, Selenium system tests.

**Spec:** `docs/superpowers/specs/2026-12-07-sidebar-settings-users-design.md`. Read it before starting any task.

## Stack (merge bottom first)

0. **Design and plan** (branch `sidebar-nav-design`, base `main`): the spec and this plan, alone.
1. **Names** (branch `nav-1-names`, base `sidebar-nav-design`): Tasks 1–4.
2. **Dashboard** (branch `nav-2-dashboard`, base `nav-1-names`): Task 5.
3. **Sidebar** (branch `nav-3-sidebar`, base `nav-2-dashboard`): Tasks 6–7.
4. **Theme** (branch `nav-4-theme`, base `nav-3-sidebar`): Task 8.
5. **Manage users** (branch `nav-5-users`, base `nav-4-theme`): Tasks 9–11.

Before each PR is pushed or opened, run the review panel (`review-panel` skill) on its title, description and diff, per the root `CLAUDE.md`. Link the stack with `gh stack link` (see `~/.claude/CLAUDE.md`).

## Global Constraints

- Read the root `CLAUDE.md`, `app/components/CLAUDE.md`, `app/controllers/CLAUDE.md` and `test/CLAUDE.md` before any task. They are binding.
- Work in the main checkout on the branch above. Never commit to `main`, force-push, or rebase a pushed branch. Never merge a PR.
- New dependencies: `phlex-icons` (gem) and `@floating-ui/dom` (importmap pin via the RubyUI generator). Nothing else.
- RubyUI components come from `bin/rails g ruby_ui:component <Name>`, which installs the `ruby_ui` 1.6.0 versions. Read the generated source in `app/components/ruby_ui/`, not the website or MCP docs: they describe a newer API. `DropdownMenu` takes `options: { placement: "top-start" }`. `DropdownMenuTrigger` defaults to `inline-block`, so pass `class: "w-full"`. `DropdownMenuItem` renders an `<a>` unless you pass `as: :div`. `AlertDialogAction` and `AlertDialogCancel` render `<button>`s, so never put a form inside them. The 1.6.0 Sidebar emits `data-sidebar=…` attributes, not `data-slot`. `CollapsibleSidebar` renders its content twice: once inside the mobile `Sheet`'s `<template>` and once for desktop. Scope assertions to the desktop copy with `[data-sidebar=sidebar]:not([data-mobile])`, or expect two matches.
- Our own icons come from `phlex-icons`' Lucide pack only (`Lucide::House(class: "size-4")`).
- Routes: `resource`/`resources` with `only:`. No custom actions.
- `admin` is never a permitted param.
- Every `FormField` that wraps an `Input` also renders a `FormFieldError`.
- Each PR passes `bin/rubocop`, `bin/rails test`, `bin/rails test:system`, `bin/brakeman --no-pager` and `bin/bundler-audit` before it is committed and pushed.
- Postgres must be running (`mise run db:start`; check with `pgrep -fl "postgres -D"`).

## Review Focus

1. **Whitespace-only names** (`"   "`): `normalizes … squish` turns them into `""`, and the `:profile` presence check rejects them. Task 1 tests this.
2. **A nameless admin opening an admin page** is sent to Settings, not given a 404 or let through. Task 3 tests this.
3. **An admin changing a user's email to one another user already has** sees the form again with "has already been taken", and nothing is saved or sent. Task 10 tests this.
4. **A crafted `DELETE /admin/users/<own id>`** is refused even though the button is hidden, and the user still exists. Task 11 tests this.
5. **A very long name** (60+ characters) is cut off with an ellipsis inside the sidebar instead of spilling out. Task 7's system test checks that the name span overflows (`scrollWidth > clientWidth`) and that the name button's right edge stays inside the sidebar.

---

## PR 1: Names (branch `nav-1-names`)

### Task 1: Name columns and `User` name behaviour

**Files:**
- Create: `db/migrate/<timestamp>_add_names_to_users.rb`
- Modify: `app/models/user.rb`, `test/fixtures/users.yml`, `test/models/user_test.rb`, `db/schema.rb` (generated)

**Interfaces:**
- Produces:
  - `users.first_name` and `users.last_name` (string, nullable).
  - `User#name_missing? -> Boolean`
  - `User#full_name -> String` (`"First Last"`, or `email_address` if `name_missing?`)
  - `User#initials -> String` (`"FL"` upcased, or the email's first letter upcased if `name_missing?`)
  - the validation context `:profile`
  - `User#accept_invitation(first_name:, last_name:, password:, password_confirmation:) -> Boolean`
  - fixtures: `admin` is Mark Starkman, `member` is Morgan Member, and `invitee` has no name.

- [ ] **Step 1: Write the failing tests** in `test/models/user_test.rb`:
  - `"names are squished"`: `User.new(first_name: "  Ada  ", last_name: " Love  lace ")` gives `"Ada"` and `"Love lace"`.
  - `"profile context requires both names"`: `users(:member)` with `first_name = "   "` is `assert_not valid?(:profile)`, has the error `"can't be blank"` on `:first_name`, and is still `valid?` (default context).
  - `"full_name and initials"`: `users(:admin).full_name == "Mark Starkman"` and `initials == "MS"`.
  - `"full_name and initials fall back to the email"`: `users(:invitee).full_name == "invitee@example.com"` and `initials == "I"`.
  - `"name_missing? when either name is blank"`: true for `users(:invitee)`, false for `users(:member)`.
  - `"accept_invitation needs names"`: `users(:invitee).accept_invitation(first_name: "", last_name: "X", password: "Foobarbaz!12", password_confirmation: "Foobarbaz!12")` returns false and the invitee is still `invited?` after `reload`. With `first_name: "Ivy"` it returns true, and `reload.full_name == "Ivy X"`.
  - Update the existing `accept_invitation` tests to pass `first_name:` and `last_name:`.

- [ ] **Step 2: Run** `bin/rails test test/models/user_test.rb`. Expected: FAIL (unknown attribute `first_name`).

- [ ] **Step 3: Implement**
  - Migration: `add_column :users, :first_name, :string` and `add_column :users, :last_name, :string`. Run `bin/rails db:migrate`.
  - `User`:
    - `normalizes :first_name, :last_name, with: ->(n) { n.squish }`
    - `validates :first_name, :last_name, presence: true, on: :profile`
    - the three methods
  - `accept_invitation` assigns the names and calls `change_password`, which now saves with `save(context: :profile)`. `change_password` gains a `context: nil` keyword passed to `save`. Password reset calls it without a context, so a nameless user can still reset their password.
  - Fixtures: add `first_name`/`last_name` to `admin` (Mark Starkman) and `member` (Morgan Member).

- [ ] **Step 4: Run** `bin/rails test test/models/user_test.rb`. Expected: PASS.

- [ ] **Step 5: Commit** with the message "Users have first and last names".

### Task 2: The invitation page asks for a name

**Files:**
- Create: `app/components/name_fields.rb`
- Modify: `app/controllers/invitations_controller.rb`, `app/views/invitations/edit.rb`, `test/controllers/invitations_controller_test.rb`, `test/system/invitations_test.rb`

**Interfaces:**
- Consumes: `User#accept_invitation(first_name:, last_name:, password:, password_confirmation:)` from Task 1.
- Produces: the module `Components::NameFields` with a private `name_fields(user)` that renders two `FormField`s:
  - label "First name", `id`/`name` `first_name`, `required: true`, `autocomplete: "given-name"`
  - label "Last name", `id`/`name` `last_name`, `required: true`, `autocomplete: "family-name"`

  Each field's `value` comes from the user, and each has a `FormFieldError` with that attribute's messages. It follows the same pattern as `Components::PasswordFields`. Tasks 3 and 10 reuse it.

- [ ] **Step 1: Write the failing tests**
  - Controller:
    - Every existing `patch invitation_path` call gains `first_name: "Ivy", last_name: "Invitee"`.
    - The edit test asserts the title `"Set up your account · Lantern"` and `input[name=first_name][required]`.
    - New test `"a missing name re-renders and keeps the invite"`: post a blank `first_name`. Expect `:unprocessable_content`, `assert @invitee.reload.invited?`, and `assert_select "[data-ruby-ui--form-field-target=error]", /can't be blank/`.
  - System test: fill in "First name" (`Fran`) and "Last name" (`Friend`) before the password fields, then click "Save and sign in". Keep asserting `"friend@example.com"` after landing: the header shows the email until Task 7, which changes the assertion to `"Fran Friend"`.

- [ ] **Step 2: Run** `bin/rails test test/controllers/invitations_controller_test.rb`. Expected: FAIL.

- [ ] **Step 3: Implement**
  - The controller passes `params[:first_name].to_s` and `params[:last_name].to_s`.
  - The view:
    - `include Components::NameFields`
    - title and `CardTitle` `"Set up your account"`
    - `name_fields(@user)` before `password_fields(@user)`
    - the button label `"Save and sign in"`

- [ ] **Step 4: Run** the controller test and `bin/rails test:system TEST=test/system/invitations_test.rb`. Expected: PASS.

- [ ] **Step 5: Commit** with the message "Invitees enter their name when they accept".

### Task 3: Settings page (names) and the name gate

**Files:**
- Create: `app/controllers/settings_controller.rb`, `app/views/settings/edit.rb`, `test/controllers/settings_controller_test.rb`, `test/system/settings_test.rb`
- Modify: `config/routes.rb`, `app/controllers/signed_in_controller.rb`, `app/components/layouts/app.rb`, `test/controllers/homes_controller_test.rb`

**Interfaces:**
- Consumes: `Components::NameFields`, `User#name_missing?`, the `:profile` context.
- Produces:
  - `resource :settings, only: %i[edit update]` (`edit_settings_path`, `settings_path`)
  - `SettingsController#settings_params` permitting `:first_name, :last_name` (Task 8 adds `:theme`)
  - `SignedInController#require_name`

- [ ] **Step 1: Write the failing tests** in `test/controllers/settings_controller_test.rb`:
  - Routing: `assert_routing({ method: "get", path: "/settings/edit" }, { controller: "settings", action: "edit" })`
  - Signed out, `get edit_settings_path` redirects to `new_session_path`.
  - `"edit shows the name form"`: for the member, the title is `"Settings · Lantern"` and `input[name=first_name][value=Morgan]` is present.
  - `"update saves names"`: `patch settings_path, params: { first_name: "Mo", last_name: "Member" }` redirects to `edit_settings_path`, `follow_redirect!` shows `[data-flash=notice]` `"Settings saved"`, and `reload.full_name == "Mo Member"`.
  - `"blank names re-render"`: `first_name: " "` gives `:unprocessable_content`, and the name is unchanged.
  - `"admin can't be set through settings"`: send `admin: true` in params. `users(:member).reload.admin?` is false.
  - Gate: `"nameless users are sent to settings"`:
    - `users(:member).update_columns(first_name: nil)`, sign in, `get home_path`: redirects to `edit_settings_path`, `follow_redirect!` shows notice `"Add your name to continue"`.
    - The same user can `get edit_settings_path` (200).
  - Gate: `"nameless admins are sent to settings from admin pages"`: the admin with `first_name: nil`, then `get admin_invitations_path`, redirects to `edit_settings_path`.
  - Gate: `"sign out still works without a name"`: `delete session_path` redirects to `new_session_path`.
  - System test `test/system/settings_test.rb`: sign in as the member, click "Settings", change First name to "Mo", click "Save", see "Settings saved" and the field shows "Mo".

- [ ] **Step 2: Run** `bin/rails test test/controllers/settings_controller_test.rb`. Expected: FAIL (no route).

- [ ] **Step 3: Implement**
  - Route.
  - `SettingsController < SignedInController`, with `skip_before_action :require_name`:
    - `before_action` sets `@user = User.find(Current.user.id)`: a separate copy, so a failed save doesn't leak unsaved values into the layout, which reads `Current.user`.
    - `edit` renders `Views::Settings::Edit.new(user: @user)`.
    - `update` does `@user.assign_attributes(settings_params)` then `@user.save(context: :profile)`. On success, it redirects to `edit_settings_path` with notice "Settings saved". On failure, it re-renders with 422.
  - `settings_params`: `params.permit(:first_name, :last_name)`.
  - `SignedInController`: `before_action :require_name`, which does `redirect_to edit_settings_path, notice: "Add your name to continue" if Current.user.name_missing?`.
  - View: a `Card` titled "Settings" containing `RailsForm(action: settings_path, method: :patch)` with `name_fields(@user)` and a `Button` "Save".
  - Temporary: add `Link(href: edit_settings_path) { "Settings" }` to the App header nav. Task 7 replaces the header.

- [ ] **Step 4: Run** `bin/rails test` and `bin/rails test:system TEST=test/system/settings_test.rb`. Expected: PASS.

- [ ] **Step 5: Commit** with the message "Settings page for names; nameless users are sent there".

### Task 4: Seeds and docs for names

**Files:**
- Modify: `db/seeds.rb`, `CLAUDE.md`, `test/CLAUDE.md`, `README.md` (only if it describes users or pages)

- [ ] **Step 1: Seeds.** Each hash gains `first_name`/`last_name`: `me@markstarkman.com` is Mark Starkman and `member@markstarkman.com` is Morgan Member. After `find_or_create_by!`, call `user.update!(attributes.slice(:first_name, :last_name))`, so existing users get names.
- [ ] **Step 2: Reseed.** Run `bin/rails db:migrate db:seed`. Then run `bin/rails runner 'puts User.pluck(:email_address, :first_name, :last_name).inspect'`, and expect both users with names.
- [ ] **Step 3: Docs.**
  - Root `CLAUDE.md` "Project state": users have names; `/settings/edit`; the name gate.
  - `test/CLAUDE.md` "Signing in": the fixture names, and that `users(:invitee)` has none.
  - `app/controllers/CLAUDE.md`: mention `SettingsController` as the singular-resource example alongside home.
- [ ] **Step 4: Run all checks** (Global Constraints). Expected: all pass.
- [ ] **Step 5: Commit** ("Seed names; document names and settings"). Run the review panel, push, and open the PR with `--base sidebar-nav-design`.

---

## PR 2: Dashboard (branch `nav-2-dashboard`)

### Task 5: `/home` becomes `/dashboard`

**Files:**
- Rename: `app/controllers/homes_controller.rb` → `dashboards_controller.rb` (`DashboardsController`), `app/views/homes/show.rb` → `app/views/dashboards/show.rb` (`Views::Dashboards::Show`), `test/controllers/homes_controller_test.rb` → `dashboards_controller_test.rb`
- Modify: `config/routes.rb`, `app/controllers/concerns/authentication.rb:39`, `app/controllers/sessions_controller.rb`, `app/controllers/invitations_controller.rb`, `app/components/layouts/public.rb`, `app/components/layouts/app.rb`, every test that uses `home_path`/`home_url` (find them with `rg -n "home_(path|url)" app test`), root `CLAUDE.md`, `app/controllers/CLAUDE.md`, `README.md` (it says `/home` is a placeholder)

**Interfaces:**
- Produces: `resource :dashboard, only: :show` (`dashboard_path`). `/home` no longer routes.

- [ ] **Step 1: Update the tests first.**
  - Routing: `/dashboard` maps to `dashboards#show`.
  - `"/home no longer routes"`: `get "/home"` gives `assert_response :not_found`.
  - Title `"Dashboard · Lantern"` and `h1` `"Dashboard"`.
  - Every `home_path` becomes `dashboard_path`.
- [ ] **Step 2: Run** `bin/rails test`. Expected: FAIL.
- [ ] **Step 3: Rename and update the code.** `rg -n "home_(path|url)|HomesController|Homes::" app config test` must return nothing afterwards.
- [ ] **Step 4: Run** `bin/rails test` and `bin/rails test:system`. Expected: PASS.
- [ ] **Step 5: Commit** with the message "Rename home to dashboard". Run all checks and the review panel, push, and open the PR with `--base nav-1-names`.

---

## PR 3: Sidebar (branch `nav-3-sidebar`)

### Task 6: `phlex-icons` with Lucide as the default

**Files:**
- Create: `config/initializers/phlex_icons.rb`, `test/initializers/phlex_icons_test.rb`
- Modify: `Gemfile`, `Gemfile.lock`, `app/components/base.rb`, `app/components/CLAUDE.md`, `CLAUDE.md` (Stack)

**Interfaces:**
- Produces: `Lucide::<Icon>(class:)` callable in every `Components::Base`/`Views::Base` subclass. `PhlexIcons.configuration.default_pack == :lucide`.

- [ ] **Step 1: Write the failing test** `test/initializers/phlex_icons_test.rb`:
  - `assert_equal :lucide, PhlexIcons.configuration.default_pack`
  - A test component `Class.new(Components::Base) { def view_template = Lucide::House(class: "size-4") }` whose `.new.call` includes `"<svg"`.
- [ ] **Step 2: Run** it. Expected: FAIL (`NameError: PhlexIcons`).
- [ ] **Step 3: Implement**
  - Run `bundle add phlex-icons`.
  - The initializer: `PhlexIcons.configure { |c| c.default_pack = :lucide }`.
  - `include PhlexIcons` in `Components::Base`.
  - Docs:
    - `app/components/CLAUDE.md` gets an "Icons" section: use `Lucide::Name(class: "size-4")`, browse names at https://lucide.dev/icons, and leave the SVGs inside generated RubyUI components alone.
    - Root `CLAUDE.md` Stack gets one line.
- [ ] **Step 4: Run** the test, then `bin/bundler-audit`. Expected: PASS, no vulnerabilities.
- [ ] **Step 5: Commit** with the message "Add phlex-icons with Lucide as the default pack".

### Task 7: The sidebar layout

**Files:**
- Generate: `bin/rails g ruby_ui:component Sidebar Sheet DropdownMenu Avatar`. `Sheet` is listed because the 1.6.0 `MobileSidebar` renders it and the generator's `dependencies.yml` has no `sidebar:` entry. Commit everything it writes, including the `@floating-ui/dom` pin in `config/importmap.rb`, `vendor/javascript/`, and `app/javascript/controllers/ruby_ui/`. Then run `bin/rubocop -a`.
- Create: `app/components/app_sidebar.rb` (`Components::AppSidebar`), `test/components/app_sidebar_test.rb`, `test/system/sidebar_test.rb`
- Modify: `app/components/layouts/app.rb`, `app/components/CLAUDE.md` (the App layout description), `test/controllers/dashboards_controller_test.rb`, `test/system/invitations_test.rb`

**Interfaces:**
- Consumes: `User#full_name`, `#initials`, `dashboard_path`, `edit_settings_path`, `admin_invitations_path` (Task 9 swaps it for `admin_users_path`).
- Produces: `Components::AppSidebar.new(user:, current_path:)`. The layout's `page(&)` becomes:

  ```
  SidebarWrapper
    AppSidebar
    SidebarInset
      top bar (md:hidden) with SidebarTrigger
      flash_messages
      yield
  ```

- [ ] **Step 1: Write the failing tests** (`test/components/app_sidebar_test.rb` as an `ActionDispatch::IntegrationTest` that `get dashboard_path`, like `layouts_test.rb`):
  - `"[data-sidebar=sidebar] a[href='#{dashboard_path}']"` with the text "Dashboard", and `[data-active=true]` on it.
  - `"[data-sidebar=footer]"` contains "Morgan Member", "member@markstarkman.com" and "MM" (the avatar fallback).
  - The menu holds `a[href='#{edit_settings_path}']` "Settings" and `form[action='#{session_path}'] input[name=_method][value=delete]`.
  - The member has no "Manage users" link. The admin has `a[href='#{admin_invitations_path}']` "Manage users".
  - The old header is gone: `assert_select "body > header", 0`.
  - `"a nameless user's settings page renders the sidebar"`: `users(:member).update_columns(first_name: nil)`, sign in, `get edit_settings_path` gives 200, the footer shows "member@markstarkman.com", and `[data-ruby-ui--avatar-target=fallback]` has the text "M".
  - `"a failed settings save keeps the saved name in the sidebar"`: `patch settings_path, params: { first_name: "", last_name: "Member" }` gives 422, and the footer still shows "Morgan Member".
  - System test `test/system/sidebar_test.rb`:
    - `"the name menu opens upward with settings and sign out"`: sign in as the member, `click_on "Morgan Member"`, then `assert_link "Settings"`. The menu's top is above the trigger's top (`evaluate_script` with `getBoundingClientRect().top`). `click_on "Sign out"` lands on `new_session_path`.
    - `"admins see manage users"`.
    - `"long names truncate"`: `users(:member).update_columns(first_name: "A" * 60)`, sign in. Then, with `D = "[data-sidebar=sidebar]:not([data-mobile])"`:
      - `evaluate_script` on `#{D} [data-sidebar=footer] span.truncate` (the first one, which holds the name) shows `scrollWidth > clientWidth`;
      - the name button's `getBoundingClientRect().right` is ≤ the `#{D}` element's `getBoundingClientRect().right`.
  - Update `test/system/invitations_test.rb` so it lands on the dashboard with `assert_text "Fran Friend"`. Its "Invite people" step becomes: `click_on` the admin's name, then `click_on "Manage users"`. Its "Sign out" step becomes: `click_on` the admin's name, then `click_on "Sign out"`.
- [ ] **Step 2: Run** the tests. Expected: FAIL.
- [ ] **Step 3: Implement `Components::AppSidebar`**
  - `Sidebar(collapsible: :offcanvas)`:
    - `SidebarHeader`: "Lantern" text linking to the dashboard.
    - `SidebarContent` › `SidebarGroup` › `SidebarMenu` › `SidebarMenuItem` › `SidebarMenuButton(as: :a, href: dashboard_path, active: current_path == dashboard_path)` with `Lucide::LayoutDashboard` and `span { "Dashboard" }`.
    - `SidebarFooter` › `DropdownMenu(options: { placement: "top-start" }, class: "w-full")`:
      - `DropdownMenuTrigger(class: "w-full")` › `SidebarMenuButton(size: :lg)` containing:
        - `Avatar(size: :sm) { AvatarFallback { user.initials } }`
        - a `div(class: "grid min-w-0 flex-1")` with `span(class: "truncate font-medium") { full_name }`, and then, unless `name_missing?` (where `full_name` is already the email), `span(class: "truncate text-xs text-muted-foreground") { email }`
        - `Lucide::ChevronsUpDown`
      - `DropdownMenuContent` holds:
        - `DropdownMenuItem(href: edit_settings_path)` with `Lucide::Settings` and "Settings"
        - for admins, `DropdownMenuItem(href: admin_invitations_path)` with `Lucide::Users` and "Manage users"
        - `DropdownMenuSeparator`
        - `DropdownMenuItem(as: :div)` wrapping `RailsForm(action: session_path, method: :delete)` with a full-width `Button(variant: :ghost, type: :submit)`, `Lucide::LogOut` and "Sign out"
  - `Layouts::App` uses it, wrapping `SidebarInset` around the top bar, the flash messages and the page. Remove `app_header`.
- [ ] **Step 4: Run** `bin/rails test` and `bin/rails test:system`. Expected: PASS. Then run `bin/importmap audit`.
- [ ] **Step 5: Commit** ("Full-height sidebar with the name menu"). Update docs: root `CLAUDE.md` Project state (the sidebar), `app/components/CLAUDE.md` (App layout and `AppSidebar`). Run all checks and the review panel, push, and open the PR with `--base nav-2-dashboard`.

---

## PR 4: Theme (branch `nav-4-theme`)

### Task 8: Light / Dark / System theme

**Files:**
- Generate: `bin/rails g ruby_ui:component RadioButton` (not installed yet). Then run `bin/rubocop -a`.
- Create: `db/migrate/<timestamp>_add_theme_to_users.rb`, `test/system/theme_test.rb`
- Modify: `app/models/user.rb`, `app/controllers/settings_controller.rb`, `app/views/settings/edit.rb`, `app/components/layouts/base.rb`, `app/assets/tailwind/application.css`, `db/seeds.rb`, `test/models/user_test.rb`, `test/controllers/settings_controller_test.rb`, `test/components/layouts_test.rb`, `test/fixtures/users.yml` (member: `theme: dark`), root `CLAUDE.md`, `app/components/CLAUDE.md` (Styling)

**Interfaces:**
- Produces:
  - `users.theme` (string, `null: false`, default `"system"`)
  - `User.themes` (`light`, `dark`, `system`)
  - `<body class="... <theme>">`

- [ ] **Step 1: Write the failing tests**
  - Model: `User.new.theme == "system"`. `users(:admin).update(theme: "blue")` is false, with an error on `:theme`.
  - Layout:
    - Signed out, `get root_url` has `body.system`.
    - Signed in as the member (fixture `dark`), `get dashboard_path` has `body.dark`, and `get root_url` (the public layout) has `body.system`.
  - Settings:
    - `patch settings_path, params: { first_name: "Morgan", last_name: "Member", theme: "light" }`, then `reload.theme == "light"`, and the following page has `body.light`.
    - The edit page has three `input[type=radio][name=theme]`, and `value=dark` is `[checked]` for the member.
  - CSS (in `test/components/layouts_test.rb`): `File.read(Rails.root.join("app/assets/tailwind/application.css"))` matches `/prefers-color-scheme: dark/` and `/\.system/`.
  - System test: sign in as the admin (`system`), open Settings, choose "Dark", click "Save". `assert_selector "body.dark"`, and the same `--background` check as below gives the dark value (`"oklch(0.145 0 0)"`). Before saving, with the OS in light mode (the browser default), it gives the light `:root` value (`"oklch(1 0 0)"`).
- [ ] **Step 2: Run** the tests. Expected: FAIL.
- [ ] **Step 3: Implement**
  - Migration: `add_column :users, :theme, :string, null: false, default: "system"`.
  - `enum :theme, { light: "light", dark: "dark", system: "system" }, default: :system, validate: true`.
  - `settings_params` permits `:theme`.
  - The Settings view gets a "Theme" `FormField` with three `label` + `RadioButton(name: "theme", value:, id: "theme_#{value}", checked: @user.theme == value)` rows: Light, Dark, System ("Match your device").
  - `Layouts::Base`: `body(class: ["bg-background text-foreground antialiased", theme])`, with a private `theme` that returns `"system"`. `Layouts::App` overrides `theme` to return `Current.user.theme`. Public pages always use `system`, even when signed in.
  - CSS:
    - Replace the `@custom-variant dark` line with a block: `&:is(.dark, .dark *) { @slot; }` plus `@media (prefers-color-scheme: dark) { &:is(.system, .system *) { @slot; } }`. It matches `<body>` itself as well as its descendants, because the class is on `<body>`.
    - Copy the `.dark { … }` variable block into `@media (prefers-color-scheme: dark) { .system { … } }`, with a comment on both blocks saying to keep them in sync.
    - Add `color-scheme: dark` to both blocks.
    - Signed-out pages now follow the OS dark setting. Add a system test that emulates dark mode (`page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [{ name: "prefers-color-scheme", value: "dark" }])`), visits `root_path`, and checks that `evaluate_script("getComputedStyle(document.body).getPropertyValue('--background').trim()")` equals the dark value from the `.dark` block (`"oklch(0.145 0 0)"`; copy it from `application.css`). Compare custom-property text, not `backgroundColor`: the colours are `oklch`, and Chrome doesn't serialize them as `rgb(...)`. The override outlives Capybara's reset, so clear it in an `ensure` (`execute_cdp("Emulation.setEmulatedMedia", features: [])`). Without that, other tests that share the browser run in dark mode, depending on test order.
  - Seeds: admin `system`, member `dark`.
- [ ] **Step 4: Run** `bin/rails db:migrate db:seed`, `bin/rails test` and `bin/rails test:system`. Expected: PASS.
- [ ] **Step 5: Commit** ("Light, dark or system theme saved per user"). Docs: root `CLAUDE.md` (the theme column), `app/components/CLAUDE.md` Styling (the body class, the `system` variant, don't use `ThemeToggle`). Run all checks and the review panel, push, and open the PR with `--base nav-3-sidebar`.

---

## PR 5: Manage users (branch `nav-5-users`)

### Task 9: Manage users list, with the invite form moved in

**Files:**
- Create: `app/controllers/admin/users_controller.rb`, `app/views/admin/users/index.rb`, `test/controllers/admin/users_controller_test.rb`
- Delete: `app/views/admin/invitations/index.rb`
- Modify: `config/routes.rb`, `app/controllers/admin/invitations_controller.rb` (only `create`; it redirects to, and re-renders, `Views::Admin::Users::Index`), `app/controllers/admin/invitations/resends_controller.rb` (redirects to `admin_users_path`), `app/components/app_sidebar.rb` (the link goes to `admin_users_path`), `test/controllers/admin/invitations_controller_test.rb`, `test/controllers/admin/invitations/resends_controller_test.rb`, `test/components/app_sidebar_test.rb`, `test/system/invitations_test.rb`, `test/controllers/settings_controller_test.rb` (the nameless-admin gate test switches from `admin_invitations_path` to `admin_users_path`)

**Interfaces:**
- Produces:
  - `namespace :admin { resources :users, only: %i[index edit update destroy]; resources :invitations, only: :create { resource :resend … } }`
  - `Views::Admin::Users::Index.new(users:, invite:)`
  - `Admin::UsersController#index`, which lists `User.order(:last_name, :first_name, :email_address)`

- [ ] **Step 1: Write the failing tests**
  - Users index:
    - 404 for the member, and a redirect when signed out.
    - The admin sees the title `"Manage users · Lantern"`, `td` "Morgan Member", `td` "member@markstarkman.com", an "Admin" badge on the admin's row, and on the invitee's row "Invited", with "—" as the name (the spec: "—" when `name_missing?`).
    - There's a Resend form for the invitee only, and `form[action='#{admin_invitations_path}']` (the invite card).
  - Invitations: `get "/admin/invitations"` gives 404. `create` redirects to `admin_users_path`. Errors re-render with the title "Manage users · Lantern".
  - Resends redirect to `admin_users_path`.
- [ ] **Step 2: Run** the tests. Expected: FAIL.
- [ ] **Step 3: Implement.** Move `invite_card`, `users_table`, `user_row` and `status_badge` into the new view, with these columns: Name, Email, Role (an "Admin" `Badge` or blank), Status (Active / Invited plus the sent date), Actions. The Actions cell is empty for now (Tasks 10–11 fill it).
- [ ] **Step 4: Run** `bin/rails test` and `bin/rails test:system`. Expected: PASS.
- [ ] **Step 5: Commit** with the message "Manage users page replaces the invitations page".

### Task 10: Edit a user

**Files:**
- Create: `app/views/admin/users/edit.rb`
- Modify: `app/controllers/admin/users_controller.rb`, `app/views/admin/users/index.rb` (an "Edit" link per row), `test/controllers/admin/users_controller_test.rb`

**Interfaces:**
- Produces: `Admin::UsersController#edit/update`, and `user_params` permitting `:first_name, :last_name, :email_address` (never `:admin`).

- [ ] **Step 1: Write the failing tests**
  - `"edit an active user's name and email"`:
    - `patch admin_user_path(users(:member)), params: { first_name: "Mo", last_name: "M", email_address: "mo@example.com" }` redirects to `admin_users_path` with notice `"Saved Mo M"`.
    - `assert_enqueued_emails 0`.
  - `"active users need names"`: a blank `last_name` gives 422.
  - `"invited users' form has email only"`: `get edit_admin_user_path(users(:invitee))` has `input[name=email_address]`, and `input[name=first_name]` has a count of 0.
  - `"changing an invited user's email sends a fresh invitation and kills the old link"`:
    - `old = users(:invitee).generate_token_for(:invitation)`
    - patch with `email_address: "fixed@example.com"`
    - `assert_enqueued_emails 1`
    - `assert_nil User.find_by_token_for(:invitation, old)`
  - `"an invited user's unchanged email sends nothing"`: `assert_enqueued_emails 0`.
  - `"a taken email re-renders"` (Review Focus 3): set the member's email to `me@markstarkman.com`. Expect 422, the error `/has already been taken/`, the member's email unchanged, and 0 emails.
  - `"admin is not permitted"`: patch the member with `admin: true`, then `assert_not reload.admin?`.
  - 404 for non-admins on edit and update.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
  - For active users, `update` does `assign_attributes(user_params)` then `save(context: :profile)`.
  - For invited users, it assigns only `email_address`. If `email_address_changed?`, it calls `save` and then `send_invitation!`, inside `User.transaction`.
  - The view:
    - `name_fields(@user)` unless `@user.invited?`
    - an email `FormField`
    - "Save" and a "Cancel" `Link` to `admin_users_path`
- [ ] **Step 4: Run.** Expected: PASS.
- [ ] **Step 5: Commit** with the message "Admins can edit users".

### Task 11: Remove a user; seed sample users

**Files:**
- Generate: `bin/rails g ruby_ui:component AlertDialog`
- Modify: `app/controllers/admin/users_controller.rb`, `app/views/admin/users/index.rb`, `db/seeds.rb`, `test/controllers/admin/users_controller_test.rb`, `test/system/manage_users_test.rb` (create), root `CLAUDE.md`, `README.md` if it mentions invitations

- [ ] **Step 1: Write the failing tests**
  - `"remove a user"`: `assert_difference("User.count", -1) { delete admin_user_path(users(:member)) }`, which redirects to `admin_users_path` with notice `"Removed Morgan Member"`. The member's sessions are gone.
  - `"admins can't remove themselves"` (Review Focus 4): `assert_no_difference` on `delete admin_user_path(users(:admin))`, with alert `"You can't remove yourself"`.
  - Index: no Remove trigger on the admin's own row.
  - System test `test/system/manage_users_test.rb`:
    - The admin opens Manage users and clicks "Remove" on Morgan Member's row. The dialog shows "Remove Morgan Member?".
    - "Cancel" keeps the row. "Remove" again, then confirm, shows "Removed Morgan Member", and the row is gone.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
  - `destroy`: if `user == Current.user`, redirect with an alert. Otherwise `user.destroy!` and redirect with a notice.
  - The row's Remove action is an `AlertDialog`:
    - trigger: `Button(variant: :destructive, size: :sm)` "Remove"
    - title "Remove <full name or email>?"
    - description "This deletes their account."
    - `AlertDialogFooter` holds `AlertDialogCancel` "Cancel", and next to it `RailsForm(action: admin_user_path(user), method: :delete) { Button(variant: :destructive, type: :submit) { "Remove" } }`. Don't use `AlertDialogAction`: it's a `<button>`, and a form can't go inside one.
- [ ] **Step 3b: Seeds.** Use the spec's table:
  - Add `light@example.com` (Lee Light, theme light) and `sam@example.com` (Sam Rivera, system).
  - Add `invitee@example.com`, with no name and a placeholder password, via `find_or_create_by!`. Then `update_columns(invitation_sent_at: Time.current) if user.invitation_sent_at.nil?`, so no email is sent.
  - Run `bin/rails db:seed` twice. After each run, `bin/rails runner 'puts User.where(email_address: %w[me@markstarkman.com member@markstarkman.com light@example.com sam@example.com invitee@example.com]).count; puts User.count'` gives 5 on the first line, and the same total on the second line both times.
- [ ] **Step 4: Run all checks.** Expected: all pass.
- [ ] **Step 5: Commit** ("Admins can remove users; seed sample users"). Docs: root `CLAUDE.md` Project state (`/admin/users` replaces `/admin/invitations`). Run the review panel, push, and open the PR with `--base nav-4-theme`. Then run `gh stack link` for the whole stack.
