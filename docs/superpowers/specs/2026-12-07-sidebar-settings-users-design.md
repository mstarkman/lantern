# Sidebar navigation, settings and user management

Date: 2026-12-07

## Intent

Lantern's signed-in pages have a placeholder header with the user's email, an
"Invite people" link for admins and a Sign out button. This replaces it with a
proper app shell: a full-height sidebar that is the only navigation once you
are signed in. It also gives every person a name (first and last, both
required), a Settings page where they manage their name and the colour theme
(light, dark or system), and gives admins a page to manage every user.

## Goals

- A full-height left sidebar on every signed-in page:
  - **Top:** a link to the Dashboard (today's `/home` placeholder, renamed).
  - **Bottom:** the user's avatar and full name. Clicking it opens a menu
    *above* it with **Settings**, **Manage users** (admins only) and
    **Sign out**.
- Every user has a first and last name, both required.
  - People who accept an invitation enter their name on the invitation page,
    along with their password.
  - People who already have an account and have no name are sent to Settings
    on their next signed-in page view and can't go anywhere else until they
    save a name.
- Settings page: edit first name, last name and theme (Light / Dark /
  System). The choice is saved on the account and every signed-in page
  follows it.
- Manage users page (admins only): see every user, invite someone, edit a
  user's name and email, and remove a user.
- `db/seeds.rb` gains names, themes and more sample users, and is re-run.

## Non-goals

- No profile photos: the avatar shows initials.
- Signed-out pages (landing, sign-in, password reset, invitation) don't get a
  theme choice: they always follow the operating system setting, even for a
  signed-in user who opens the landing page. Only the App layout uses the
  saved theme.
- No changing your own email or password from Settings (password reset
  already exists).
- No admin control over who is an admin (`admin` stays console-only, see
  root `CLAUDE.md`).
- No soft delete or deactivation: removing a user deletes them.

## Anti-goals

- The page must not flash light before switching to dark.
- An existing user must never be locked out because they have no name yet: the
  name gate sends them to Settings, it doesn't block sign-in or password reset.
- An admin must not be able to remove themselves (that could leave the app
  with no admin).

## Constraints

- RubyUI components for everything (`app/components/CLAUDE.md`): `Sidebar`,
  `DropdownMenu`, `Avatar`, `AlertDialog`, `RadioButton`, plus what's
  installed. Use the versions the installed `ruby_ui` 1.6.0 gem generates,
  which are older than the RubyUI website and MCP docs. In particular,
  `DropdownMenu` sets its placement with `options: { placement: "top-start" }`.
- RESTful routes only (`app/controllers/CLAUDE.md`).
- Two new dependencies, both approved by the user:
  - the `phlex-icons` gem, with Lucide as the default icon pack (see Icons);
  - the `@floating-ui/dom` JS package, which RubyUI's `DropdownMenu` needs.
    `bin/rails g ruby_ui:component DropdownMenu` pins it with importmap.

  No other gems or JS packages.
- Minitest + fixtures (`test/CLAUDE.md`).

## Approaches considered (theme storage)

| | Approach | Trade-off |
|---|---|---|
| **A (chosen)** | `theme` column on `users`; the server renders the theme class on `<body>` | Follows the person to every device; no flash. Needs a migration. |
| B | `localStorage`, as RubyUI's `ThemeToggle` does | No DB change, but per device, flashes light before switching, and it's the only setting not stored on the account. |
| C | Cookie | No flash, but still per browser and a second copy to keep in sync with the form. |

The user picked **A**.

For the sidebar there is one sensible way: RubyUI's `Sidebar`
(`collapsible: :offcanvas`). It's always open on desktop, and below the `md`
breakpoint it becomes a slide-out `Sheet`, opened with a `SidebarTrigger` in a
thin top bar. A hand-built `<aside>` would duplicate what the component
already does.

## Design

### Data

Migrations on `users` (names in PR 1, theme in PR 4; see Delivery):

- `first_name` string, `last_name` string: both nullable in the database,
  because invited users and existing users have none yet.
- `theme` string, `null: false`, `default: "system"`.

`User`:

- `enum :theme, { light: "light", dark: "dark", system: "system" }, default: :system, validate: true`.
- `normalizes :first_name, :last_name, with: ->(n) { n.squish }`.
- `validates :first_name, :last_name, presence: true, on: :profile`. The
  validation context keeps password resets and invitations working for users
  who have no name yet. Settings, invitation acceptance and the admin edit
  form all save with `save(context: :profile)`.
- `name_missing?` returns true when either name is blank.
- `full_name` returns `"#{first_name} #{last_name}"`, or the email address if
  either name is blank.
- `initials` returns the first letter of each name, or the email's first
  letter if either name is blank.

  These fallbacks matter because a nameless user is sent to Settings, and that
  page still renders the sidebar.
- `accept_invitation` takes `first_name:` and `last_name:` too, and saves in
  the `:profile` context.

### Routes

```ruby
resource :dashboard, only: :show          # replaces resource :home
resource :settings, only: %i[edit update] # SettingsController

namespace :admin do
  resources :users, only: %i[index edit update destroy]
  resources :invitations, only: :create do  # index removed: the form lives on admin/users#index
    resource :resend, only: :create, module: :invitations
  end
end
```

`/home` and `/admin/invitations` (index) go away. Every `home_path` becomes
`dashboard_path`: sign-in, invitation acceptance, the landing page's
"Open Lantern" link, and the tests.

### Name gate

`SignedInController` gets `before_action :require_name`. When
`Current.user.name_missing?`, it redirects to `edit_settings_path` with the
notice "Add your name to continue". `SettingsController` skips it.
`SessionsController#destroy` inherits `ApplicationController`, not
`SignedInController`, so signing out still works.

### Layout: `Components::Layouts::App`

```
┌──────────────┬─────────────────────────────────────┐
│ Lantern      │                                     │
│              │                                     │
│ ▣ Dashboard  │         page content (main)         │
│              │                                     │
│              │                                     │
│              │  ┌───────────────┐                  │
│              │  │ Settings      │ ← menu opens up  │
│              │  │ Manage users  │   (admins only)  │
│              │  │ ───────────── │                  │
│              │  │ Sign out      │                  │
│ ┌──┐         │  └───────────────┘                  │
│ │MS│ Mark S… ⌃                                     │
└──────────────┴─────────────────────────────────────┘
```

- `SidebarWrapper` › `Sidebar(collapsible: :offcanvas)` with:
  - `SidebarHeader`: the "Lantern" wordmark.
  - `SidebarContent` › `SidebarMenu`: a Dashboard `SidebarMenuButton`
    (`as: :a`, `active:` when on the dashboard).
  - `SidebarFooter`: a `DropdownMenu` whose trigger is a `SidebarMenuButton`
    (`size: :lg`) holding an `Avatar` with `AvatarFallback` initials, the full
    name and the email underneath. `DropdownMenu(options: { placement:
    "top-start" })` makes the `DropdownMenuContent` open upward. It holds
    Settings, Manage users (`if Current.user.admin?`), a separator, and
    Sign out (a `RailsForm` `DELETE session_path` with a `Button`, as today).
- `SidebarInset` (the `<main>`) holds a thin top bar with a `SidebarTrigger`,
  shown only below `md`, then flash messages and the page.
- The header with the email and the "Invite people" link is removed.

### Icons

- Add `phlex-icons` to the `Gemfile` (`bundle add phlex-icons`).
- `config/initializers/phlex_icons.rb` sets
  `PhlexIcons.configuration.default_pack = :lucide`, so a pack-less name such
  as `Icon("house")` means Lucide's house.
- `Components::Base` includes `PhlexIcons`. `Views::Base` inherits it, so any
  component or view can call `Lucide::House(class: "size-4")`.
- Our own code uses Lucide icons only: `Lucide::LayoutDashboard` for
  Dashboard, `Lucide::Settings`, `Lucide::Users` for Manage users,
  `Lucide::LogOut`, and `Lucide::ChevronsUpDown` on the name button.
- The inline SVGs inside RubyUI's generated components (e.g. the
  `SidebarTrigger` icon) are left as generated.
- `app/components/CLAUDE.md` gains a short "Icons" section saying this, and
  the root `CLAUDE.md` Stack section mentions the gem.

### Theme

- `Components::Layouts::Base` puts the theme class on `<body>` from a
  private `theme` method that returns `"system"`. `Layouts::App` overrides it
  with `Current.user.theme` (`"light"`, `"dark"` or `"system"`), so public
  pages always follow the OS. *(Builder's call: not `<html>`, because Turbo Drive swaps
  `<body>` on each visit but never updates `<html>` attributes. With the class
  on `<html>`, the theme would go stale after saving Settings, signing in and
  signing out until a hard refresh. The `.dark` variable block and the
  `dark` variant work the same on `<body>`.)*
- `app/assets/tailwind/application.css`:
  - `@custom-variant dark` becomes `&:is(.dark, .dark *)`, plus
    `&:is(.system, .system *)` inside `@media (prefers-color-scheme: dark)`.
    The class is on `<body>`, so the variant must match `<body>` itself as
    well as its descendants.
  - The `.dark` variable block is repeated for `.system` inside that media
    query.
  - Both blocks set `color-scheme: dark`, so native controls (radio buttons,
    scrollbars) match.
  - Signed-out pages, including the landing page, now follow the OS dark
    setting. Until now they were always light.

  Light and Dark are fixed by the server. System is pure CSS and changes live
  with the OS, with no JavaScript and no flash.
- RubyUI `ThemeToggle` is not used.
- The Settings form uses a `RadioButton` group (Light / Dark / System).
  Saving redirects back to Settings with a notice. Turbo renders the new
  `<body>`, so the new class applies straight away.

### Settings page (`SettingsController#edit/update`, `app/views/settings/edit.rb`)

- A `Card` with `FormField`s for first name and last name (both `required`,
  each with a `FormFieldError`), the theme radio group, and Save.
- The controller edits `User.find(Current.user.id)`, not `Current.user`, so a
  failed save doesn't leak unsaved values into the sidebar or the `<body>`
  theme class rendered on the 422 page.
- Permitted params: `first_name`, `last_name`, `theme` only.

### Invitation page

`app/views/invitations/edit.rb` gains First name and Last name fields above
the password fields. Its heading changes to "Set up your account".

### Manage users (`Admin::UsersController`, `app/views/admin/users/*.rb`)

- **index:** at the top, the invite card moved from today's invitations page
  (it posts to `admin_invitations_path`, and the redirect target changes to
  `admin_users_path`). Below it, a `Table` with a row per user:
  - Name: "—" when `name_missing?`, otherwise `full_name`. The table has its
    own Email column, so the email fallback isn't needed here.
  - Email.
  - Role: an "Admin" `Badge`.
  - Status: Active or Invited, plus the sent date.
  - Actions: Edit, Resend (invited only, as today), and Remove (hidden on
    your own row).
- **edit/update:** permitted params are `first_name`, `last_name` and
  `email_address`, and never `admin`.
  - **Active users:** the form has first name, last name and email. Names are
    required (`:profile` context).
  - **Invited users:** the form has email only, because the invitee enters
    their own name when they accept.
  - **Changing an invited user's email** also calls `send_invitation!`, which
    re-stamps `invitation_sent_at` and sends a new link to the new address.
    That kills the old link: the token depends on `invitation_sent_at` and
    not on the email, so without this, a link sent to a mistyped address
    would stay valid for 7 days.
  - **Changing an active user's email** changes their sign-in address. Their
    sessions are kept and no email is sent.

  *(Builder's calls.)*
- **destroy:** an `AlertDialog` confirm ("Remove Jane Doe? This deletes their
  account.") and then a `DELETE`. Removing yourself is rejected in the
  controller, not just hidden. Sessions are deleted through the existing
  `dependent: :destroy`.
  - In 1.6.0, `AlertDialogAction` renders a `<button>`. So the confirm is a
    `RailsForm(method: :delete)` holding a destructive `Button`, placed in
    `AlertDialogFooter` next to `AlertDialogCancel`. Don't put a form inside
    `AlertDialogAction`.
  - Two admins removing each other at the same moment could leave no admin.
    That's recoverable from the console (`bin/rails runner`), so it isn't
    guarded.
- Non-admins get a 404 (`Admin::BaseController`).

### Seeds (`db/seeds.rb`, development only, idempotent)

| Email | Name | Admin | Theme | State |
|---|---|---|---|---|
| me@markstarkman.com | Mark Starkman | yes | system | active |
| member@markstarkman.com | Morgan Member | no | dark | active |
| light@example.com | Lee Light | no | light | active |
| sam@example.com | Sam Rivera | no | system | active |
| invitee@example.com | (none) | no | system | invited (`invitation_sent_at` set, no email sent) |

Names and themes are set with `update!` so re-seeding fills in users that
already exist. Every PR that changes seeds runs `bin/rails db:migrate
db:seed` against the development database. `test/db/seeds_test.rb` still
passes (no users outside development).

## Delivery: a stack of PRs

The numbering matches the plan.

0. **This design doc and the plan** (targets `main`).
1. **Names:** the name-columns migration, model, invitation page fields, the
   name gate, the Settings page with names only, fixtures, and seeds.
2. **Dashboard:** the `/home` → `/dashboard` rename. Old `/home` bookmarks
   will 404.
3. **Sidebar:**
   - the `phlex-icons` gem (Lucide default);
   - the RubyUI `Sidebar`, `Sheet`, `DropdownMenu` and `Avatar` install
     (`Sheet` because the 1.6.0 mobile sidebar renders one, and its generator
     doesn't pull it in);
   - the new App layout.
4. **Theme:** the `theme` column migration, the theme field on Settings
   (RubyUI `RadioButton`), the `<body>` class and the CSS variant, plus seed
   themes.
5. **Manage users:** `Admin::UsersController`, the invite form moved there,
   edit, remove (RubyUI `AlertDialog`), and seed sample users.

## Left to the builder

- Exact Lucide icon names beyond those listed under Icons.
- Exact copy for notices and empty states.
- How to split system tests across PRs. Each PR adds system tests for what a
  user can see in it.
- Updating `README.md`, root `CLAUDE.md` (routes, models line),
  `app/components/CLAUDE.md` (App layout description) and
  `app/controllers/CLAUDE.md` examples that mention `home`.
