# Components and Phlex views (RubyUI)

Lantern's UI is built from RubyUI components (https://www.rubyui.com), which are Phlex classes. Don't hand-write markup for something RubyUI already has a component for.

## Layout

- `app/components/ruby_ui/<name>/*.rb`: RubyUI components, copied in by the generator. They are our code now, so edit them here when they need to change. Reference them as `RubyUI::Card`, `RubyUI::Badge`, etc. (`config/initializers/ruby_ui.rb` sets up that namespace).
- `app/components/base.rb`: `Components::Base`, the base class for our own components. It includes the `RubyUI` kit, so inside any subclass you can call `Card { ... }` instead of `render RubyUI::Card.new { ... }`.
- `app/components/<name>.rb`: our own reusable components, as `Components::<Name> < Components::Base`.
- `app/components/layouts/`: the application layout. There is no `application.html.erb`. Put page-wide chrome in a layout, not in page views.
  - `public.rb`: `Components::Layouts::Public`, for pages anyone can see (site header, `<main>`, footer). `ApplicationController` sets it with `layout -> { Components::Layouts::Public }`.
  - `app.rb`: `Components::Layouts::App`, for signed-in pages: a full-height sidebar (`app_sidebar.rb`, `Components::AppSidebar`) beside the page in `SidebarInset` (which renders `<main>`). The sidebar has Dashboard at the top, and at the bottom the user's avatar and name, which open a menu upward with Settings, Manage users and Manage budgets (admins only) and Sign out. On small screens it slides out from a trigger in a top bar. The RubyUI Sidebar renders its content twice (a mobile Sheet copy marked `data-mobile` and the desktop copy), so tests scope to `[data-sidebar=sidebar]:not([data-mobile])`. Flash messages on signed-in pages are RubyUI toasts, not alerts (see "Flash messages" below). `SignedInController` sets it with `layout -> { Components::Layouts::App }`; controllers for signed-in pages inherit `SignedInController`. Start every signed-in page view with `Components::Page` (see below); don't hand-write the column.
  - `base.rb`: `Components::Layouts::Base`, the shared `<html>`/`<head>` and `flash_messages` (inline `Alert`s, used by `Layouts::Public`). Never use it as a layout directly. A layout subclass defines `page(&)` to render the `<body>` contents. A page sets the `<title>` with `content_for(:title, "...")` (include `Phlex::Rails::Helpers::ContentFor` in the view) and adds `<head>` tags with `content_for(:head) { ... }`. Mailers still use the ERB `app/views/layouts/mailer.*.erb`.
- `app/views/base.rb`: `Views::Base`, the base class for page views. Put page views in `app/views/<controller>/<action>.rb` as `Views::<Controller>::<Action> < Views::Base`, and render them from the controller with `render Views::Landing::Index.new`.

## Flash messages

- Public pages (`Layouts::Public`) show `flash` as inline `Alert`s with `data-flash="<key>"`.
- Signed-in pages (`Layouts::App`) show `flash` as toasts: `ToastRegion(position: :top_center, ...)` inside `SidebarWrapper` (it needs the wrapper's `--sidebar-width`). On narrow screens `max-md:top-12!` drops the toasts below the top bar so they never cover the sidebar trigger. From `md` up, `md:left-[calc(50%+var(--sidebar-width)/2)]!` centers them over the area beside the sidebar, which is where `Components::Page` centers `:form` and `:table` pages, so a toast lines up with the form or table. This assumes the desktop sidebar can't collapse (its only trigger is in the `md:hidden` top bar): if you ever make it collapsible on desktop, change this offset too, or toasts will sit half a sidebar width off center. `test/system/settings_test.rb` checks the centering. Each message is an `li#flash-<key>` that appears at the top center and closes after 4 seconds. Test them with `assert_select "#flash-success", "..."`.
- Pick the flash key by what the message means, because it sets the toast's color. `SignedInController` adds `success:`, `warning:` and `error:` (`add_flash_types`), so `redirect_to path, success: "Saved"` works. RubyUI maps each key to a variant (`RubyUI::Toast::FLASH_VARIANTS`):
  - `success:` → green, for something that worked ("Settings saved", "Removed Morgan Member").
  - `warning:` → amber (`alert:` maps here too, but prefer `warning:` on signed-in pages), when nothing changed and the user should know why ("… has already accepted their invitation").
  - `error:` → red, when the action was refused ("You can't remove yourself").
  - `notice:` → neutral (info), for plain information ("Add your name to continue").
- The colors live in `RubyUI::ToastItem#variant_classes` (`app/components/ruby_ui/toast/toast_item.rb`), a Lantern addition to the generated file: a tinted border and background mixed into the opaque `--popover` color, and a colored icon, from the theme's `--success`, `--warning` and `--destructive-foreground`. Don't use RubyUI's own `rich_colors:` option: in this version `toaster_controller.js` declares `richColors` but never reads it.
- Keep `turbo_permanent: false`. `ToastRegion` marks itself `data-turbo-permanent` by default, so after a Turbo redirect the browser keeps the old page's region and the new flash never appears. The system tests that `assert_text` a flash message fail without it.
- To show a toast from JavaScript, call `window.RubyUI.toast.success("...")` (also `.error`, `.warning`, `.info`).

## Page column

- `Components::Page` (`app/components/page.rb`): the content column and `<h1>` of every signed-in page. `render Components::Page.new(title: "Dashboard") do ... end` (the block is optional, for a page that is only a heading), with an optional `width:`:
  - `:wide` (`max-w-6xl`, the default): left-aligned content such as Dashboard.
  - `:form` (`max-w-2xl`, centered): a single form card (Settings, Edit user).
  - `:table` (`max-w-4xl`, centered): pages with a table, with or without a form (Manage users, Manage budgets).
- Cards inside a `:form` or `:table` page take no `max-w-*` of their own.
- Don't hand-write the column: `SidebarInset` is a flex column, so a wrapper without `w-full` silently shrinks to its content.

## Breadcrumbs and the rich-text editor

- `Components::Page.new(title:, breadcrumbs: [ [ "Dashboard", dashboard_path ], [ "Household" ] ])` shows a breadcrumb trail above the `<h1>`. Each entry is `[label, path]`; the last is `[label]` and is the current page. Omit `breadcrumbs:` for top-level pages.
- For a rich-text field, render the Lexxy element in a form: `tag(:"lexxy-editor", id: "description", name: "budget_request[description]", class: "lexxy-content", value: html, attachments: "false", tables: "false", placeholder: "...")`, with `html` from `record.description&.body&.to_html.to_s`. Keep `class: "lexxy-content"` (Lexxy's own helper adds it): its list, heading and quote styles are scoped to that class. Permit the param as a plain string. Don't render the saved HTML elsewhere; show `to_plain_text`.

## Empty states

Every list page, and every list inside a page (a table, a grid of tiles, a card listing records), shows an empty state when it has nothing in it. Never render an empty table, an empty grid or a bare line of grey text. When you add a new list, add its empty state in the same PR, with a test and a screenshot of it.

- Use `Components::EmptyState` (`app/components/empty_state.rb`), built on RubyUI's `Empty`:

  ```ruby
  render Components::EmptyState.new(icon: :wallet, title: "No budgets yet",
                                    description: "When someone adds you to a budget, it will show up here.") do
    Link(href: admin_budgets_path) { "Create a budget" }   # optional actions
  end
  ```

  - `icon:` is a Lucide name as a snake_case symbol (`:wallet`, `:user_plus`). Pick the icon the list's items use elsewhere.
  - `title:` says what's missing, in a few words ("No budgets yet", "It's just you so far").
  - `description:` is one sentence on how the list gets filled: what the person can do, or what will happen.
  - The block holds buttons (`Link` or a `RailsForm` button), only when the person can act and the way to act isn't already right above it. Show only actions the person is allowed to take (the Dashboard shows "Create a budget" to app admins only).
  - `bordered: false` inside a `Card`, so there's no box inside a box (the Members card on a budget's edit page). It stands alone otherwise.
- The empty state replaces the whole list (table headers included), not just its rows. A list that can never be empty (Manage users always has you) shows its empty state when only the always-present row is left, below that row.
- The empty state's root has `data-empty-state`, and its title is `role="heading"` with `aria-level="2"`. Test it with `assert_select "[data-empty-state] [role=heading]", "No budgets yet"`.
- Current uses: Dashboard (no budgets), Manage budgets (no budgets), Manage users (only you), a budget's edit page (no members), a budget's requests page (no requests in the month, or none from the chosen requester).

## Forms and password fields

- `Components::RailsForm` (`app/components/rails_form.rb`): use it for every form, never a bare `form` or `RubyUI::Form`. `RailsForm(action: path, method: :patch) { ... }` adds the CSRF token and the hidden `_method` input for PATCH, PUT and DELETE.
- `Components::NameFields` (`app/components/name_fields.rb`): a module. Include it in a view and call `name_fields(user)` inside a form to render the required First name and Last name fields with server-side errors. Use it wherever a person enters a name; don't hand-write name inputs.
- `Components::PasswordFields` (`app/components/password_fields.rb`): a module. Include it in a view and call `password_fields(user)` inside a form to render the new-password and confirmation fields with the password rules hint and server-side errors.

- Every `FormField` that wraps an `Input` must also render a `FormFieldError` (even an empty one), because the form-field Stimulus controller writes client-side validation messages into it and throws without it.

## Adding a component

1. Check the component's API with the `ruby-ui` MCP server or https://www.rubyui.com/docs.
2. Run `bin/rails g ruby_ui:component <Name> [<Name> ...]` (e.g. `bin/rails g ruby_ui:component Card Badge`). Commit everything it generates, including any Stimulus controllers it adds under `app/javascript/controllers/ruby_ui/` and pins in `config/importmap.rb`.
3. Run `bin/rubocop -a` afterwards: generated files may need autocorrecting.

## Confirming destructive actions

- Use `AlertDialog`. `AlertDialogAction` renders a `<button>`, and a form can't go inside a button, so put the confirm button in its own `RailsForm` (e.g. `method: :delete`) next to `AlertDialogCancel` in `AlertDialogFooter`. See `remove_dialog` in `app/views/admin/users/index.rb`.

## Icons

- Icons come from the `phlex-icons` gem, with Lucide as the default pack (`config/initializers/phlex_icons.rb`). `Components::Base` includes `PhlexIcons`, so any component or view can call `Lucide::House(class: "size-4")`. Browse names at https://lucide.dev/icons: the class is the icon name in CamelCase (`layout-dashboard` → `Lucide::LayoutDashboard`).
- Use Lucide for our own icons. Leave the inline SVGs inside generated RubyUI components (e.g. `SidebarTrigger`) as generated.

## Styling

- Each user picks a theme in Settings (`users.theme`: `light`, `dark` or `system`). The layout puts it on `<body>` as a class (`Layouts::Base#theme`, which is `"system"` on public pages and `Current.user.theme` in `Layouts::App`). Tailwind's `dark:` variant applies under `.dark`, and under `.system` when the device is in dark mode (`@custom-variant dark` in `application.css`). Don't use RubyUI's `ThemeToggle`: it stores the choice in the browser, not on the account.
- Theme colors are CSS variables in `app/assets/tailwind/application.css` (`--primary`, `--muted`, etc.). The dark values live in two blocks that must stay identical: `.dark` and `.system` inside `@media (prefers-color-scheme: dark)`. Use the semantic classes (`bg-primary`, `text-muted-foreground`) rather than raw Tailwind colors, so the theme stays consistent.
- The brand accent is Tailwind's indigo, as theme variables in `application.css` (light values in `:root`, dark values in both dark blocks): `--brand` (icons, text and primary focus rings: indigo-600, indigo-300 in dark), `--brand-muted` (soft fills: indigo-50, indigo-500 at 15% in dark), `--brand-border` (outlines: indigo-200, indigo-900 in dark) and `--brand-border-strong` (hover outlines: indigo-400, indigo-700 in dark), and `--brand-solid`, `--brand-solid-hover` and `--brand-solid-foreground` (solid fills: indigo-600 with white text in both modes; hover indigo-700, indigo-500 in dark). Use them as `text-brand`, `bg-brand-muted`, `border-brand-border`, `bg-brand-solid` and so on, never raw `indigo-*` classes. Lantern additions to RubyUI that use them: `Badge(variant: :brand)` in `app/components/ruby_ui/badge/badge.rb`, and the `:primary` variant of `Button` and `Link` (`app/components/ruby_ui/button/button.rb`, `app/components/ruby_ui/link/link.rb`), which is indigo instead of `bg-primary`, with a 2px `ring-brand` focus ring and a `ring-offset-background` gap so the ring stands out from the indigo fill. If you regenerate either component, keep that change (`test/components/primary_button_test.rb` fails without it). `--primary` itself is unchanged (near-black in light mode, near-white in dark), so checkboxes, radio buttons, `Badge(variant: :primary)` and the logo tile keep it. The dashboard's budget tiles also use the accent (indigo outline, the wallet icon on a `bg-brand-muted` square, and the brand Admin badge); keep it light, for things a user can click or a status worth noticing.
- Classes passed to a component (`Card(class: "p-8")`) are merged with its defaults by `tailwind_merge`, so a caller's class wins over a conflicting default.

## Logo and icons

- `Components::Logo` (`app/components/logo.rb`) is the Lantern mark: an amber flame on a rounded tile. Use `render Components::Logo.new(wordmark: true)` wherever the app shows its name as a brand (the public header and the sidebar header do), and `render Components::Logo.new(size: "size-6")` for the mark alone at another size (the mobile top bar in `Layouts::App` does). Don't redraw the flame anywhere else.
- Two versions, named by mode:
  - **Light-mode version:** near-black tile `#171717` (`fill-primary`), flame `#f59e0b`, core `#fde68a`.
  - **Dark-mode version** (wherever `dark:` applies: the `dark` theme, or `system` on a device in dark mode): white tile `#fafafa` (`fill-primary`), flame `#d97706`, core `#fcd34d`.
  - The tile hex values are the theme's `--primary` (`oklch(0.205 0 0)` light, `oklch(0.985 0 0)` dark, in `app/assets/tailwind/application.css`). If `--primary` changes, change the tile fills in `public/icon.svg` and `public/icon.png` to match.
- The flame colors are exact hex classes (`Components::Logo::FLAME_FILL`, `CORE_FILL`), not `fill-amber-*`: Tailwind v4's amber scale is oklch and doesn't match these hex values.
- `public/icon.svg` is the favicon: the same paths and colors, with a `prefers-color-scheme: dark` rule, so it follows the browser's theme rather than the app's. If you change the drawing or a color, change both files. `test/config/icons_test.rb` fails if they drift.
- `public/icon.png` (512x512) is used for `apple-touch-icon`, the PWA manifest and browsers without SVG favicons. It is the light-mode version (near-black tile) as a full square with no rounded corners, because iOS and Android round it themselves. To regenerate it:
  1. Copy `public/icon.svg` to `tmp/icon-png.svg`.
  2. In the copy, delete the `<style>` block and the `rx` attribute on the `<rect>`, and add the light-mode fills inline: `fill="#171717"` on the `<rect>`, `fill="#f59e0b"` on the first `<path>`, `fill="#fde68a"` on the second.
  3. Run `ruby -rvips -e 'Vips::Image.svgload("tmp/icon-png.svg").flatten(background: [23, 23, 23]).write_to_file("public/icon.png", compression: 9, strip: true)'`.
- Browsers cache favicons hard, and production serves `public/` with a one-year cache, so every icon link carries a version: `Components::Logo.icon_path("icon.svg")` gives `/icon.svg?v=<ICON_VERSION>`. Link icons only through `icon_path`, as `app/components/layouts/base.rb` and `app/views/pwa/manifest.json.erb` do. The static error pages in `public/*.html` can't run Ruby, so they hard-code both links with `?v=`. Whenever you change `public/icon.svg` or `public/icon.png`:
  1. Bump `Components::Logo::ICON_VERSION`.
  2. In each error page (`public/400.html`, `404.html`, `406-unsupported-browser.html`, `422.html`, `500.html`), change the `?v=` to match.
  3. Add the new files' digests to `ICON_DIGESTS` in `test/config/icons_test.rb` (`shasum -a 256 public/icon.svg public/icon.png`).
  `test/config/icons_test.rb` fails if an icon file changes without a bump, or if an error page's `?v=` doesn't match.
