# Components and Phlex views (RubyUI)

Lantern's UI is built from RubyUI components (https://www.rubyui.com), which are Phlex classes. Don't hand-write markup for something RubyUI already has a component for.

## Layout

- `app/components/ruby_ui/<name>/*.rb`: RubyUI components, copied in by the generator. They are our code now, so edit them here when they need to change. Reference them as `RubyUI::Card`, `RubyUI::Badge`, etc. (`config/initializers/ruby_ui.rb` sets up that namespace).
- `app/components/base.rb`: `Components::Base`, the base class for our own components. It includes the `RubyUI` kit, so inside any subclass you can call `Card { ... }` instead of `render RubyUI::Card.new { ... }`.
- `app/components/<name>.rb`: our own reusable components, as `Components::<Name> < Components::Base`.
- `app/components/layouts/`: the two application layouts. There is no `application.html.erb`. Put page-wide chrome in a layout, not in page views.
  - `public.rb`: `Components::Layouts::Public`, for pages anyone can see (site header with "Sign in", `<main>`, footer). `ApplicationController` sets it with `layout -> { Components::Layouts::Public }`.
  - `authenticated.rb`: `Components::Layouts::Authenticated`, for signed-in pages (app header with the user's email, an "Admin" link for admins, a "Settings" link and `Components::SignOutButton`, `<main>`). `AuthenticatedController` sets it, so a controller gets it by inheriting `AuthenticatedController`.
  - `base.rb`: `Components::Layouts::Base`, the shared `<html>`/`<head>` and flash messages. Never use it as a layout directly. A layout subclass defines `page(&)` to render the `<body>` contents. Layouts can call `current_user` and `signed_in?`. A page sets the `<title>` with `content_for(:title, "...")` (include `Phlex::Rails::Helpers::ContentFor` in the view) and adds `<head>` tags with `content_for(:head) { ... }`. Mailers still use the ERB `app/views/layouts/mailer.*.erb`.
- `app/views/base.rb`: `Views::Base`, the base class for page views. Put page views in `app/views/<controller>/<action>.rb` as `Views::<Controller>::<Action> < Views::Base`, and render them from the controller with `render Views::Landing::Index.new`.

## Adding a component

1. Check the component's API with the `ruby-ui` MCP server or https://www.rubyui.com/docs.
2. Run `bin/rails g ruby_ui:component <Name> [<Name> ...]` (e.g. `bin/rails g ruby_ui:component Card Badge`). Commit everything it generates, including any Stimulus controllers it adds under `app/javascript/controllers/ruby_ui/` and pins in `config/importmap.rb`.
3. Run `bin/rubocop -a` afterwards: generated files may need autocorrecting.

## Styling

- Theme colors are CSS variables in `app/assets/tailwind/application.css` (`--primary`, `--muted`, etc., with `.dark` overrides). Use the semantic classes (`bg-primary`, `text-muted-foreground`) rather than raw Tailwind colors, so the theme stays consistent.
- Classes passed to a component (`Card(class: "p-8")`) are merged with its defaults by `tailwind_merge`, so a caller's class wins over a conflicting default.

### Keep the WorkOS sign-in page in step

Sign-in happens on a page WorkOS hosts (AuthKit), so this repo's CSS doesn't reach it. Its branding is stored in WorkOS. When a change touches Lantern's look (theme variables in `app/assets/tailwind/application.css`, `--radius`, the font, the app name, or `public/icon.*`), update the WorkOS branding in the same piece of work and say so in the PR. Skip it for changes that don't affect those values.

How to update it, with the WorkOS MCP server (`.mcp.json`, server `workos`):

1. Read the current branding: `query` with `operation: "environmentAppBranding"`, `environment_id: "environment_01M94CPF0ZDN1PA9AKBP6VBFWB"` (Staging).
2. Write the new values: `mutate` with `operation: "updateAppBranding"`, the same `environment_id`, and `variables` holding `id: "app_branding_01M94CPF1WMWQVQS3AWSGPXNNZ"`, `environmentId: "environment_01M94CPF0ZDN1PA9AKBP6VBFWB"`, and only the fields that change. Colors are hex strings, so convert the `oklch(...)` values to hex.
3. Read it back (step 1) to confirm, then update the table below.
4. Branding applies to the whole Staging environment, not only the Lantern app. Production, once it exists, has its own branding to update the same way.

Current WorkOS branding and the theme values it mirrors:

| WorkOS field | Value | Lantern source |
| --- | --- | --- |
| `displayName` | `Lantern` | app name |
| `authkitSignInHeadingText` | `Sign in to Lantern` | app name |
| `theme` | `System` | light/dark follows the OS, as `.dark` does |
| `radius` | `Medium` | `--radius: 0.625rem` |
| `lightPageBackgroundColor` | `#ffffff` | `--background` (light) |
| `lightButtonBackgroundColor` / `lightLinkColor` | `#171717` | `--primary` (light) |
| `lightButtonForegroundColor` | `#fafafa` | `--primary-foreground` (light) |
| `darkPageBackgroundColor` | `#0a0a0a` | `--background` (dark) |
| `darkButtonBackgroundColor` / `darkLinkColor` | `#fafafa` | `--primary` (dark) |
| `darkButtonForegroundColor` | `#171717` | `--primary-foreground` (dark) |
| font, logo, favicon | WorkOS defaults (not set) | |

Logos and favicons are images: upload one with `createAppBrandingAsset` and pass the returned path to the matching `*Path` field, or upload it in the WorkOS dashboard.
