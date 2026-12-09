# Budget requests page

Date: 2026-12-08

Approved design (screenshots): https://claude.ai/artifact/BEc2GHxk7wEVB5LrA3GH2r

## Intent

Each budget gets a requests page: the things its members want to spend money
on, one month at a time. A member picks the month to look at, sees that
month's requests and their total, and can add, edit and delete requests. It
builds on the `BudgetRequest` model from #61 (see
`2026-12-08-budget-requests-design.md`), which has no UI yet.

## Goals

- A requests page for each budget, showing one month's requests.
- Move between months from that page; it opens on the current month. The
  months you can see are the current month, the next month and the 6 months
  before the current one (8 in all). The user set this window.
- Jump straight to any month in that window, not only step through it.
- Filter the month's requests by who requested them.
- The budget's own page links to its requests page, and the requests page
  (and its New and Edit pages) show where you are with a breadcrumb.
- Add a request, edit one, and delete one (with a confirmation).
- A request has a title, a rich-text description and a dollar amount. Its
  month and `completed` flag are also editable.

- The app runs in US Eastern time (`config.time_zone = "Eastern Time (US &
  Canada)"`, set by the user), so "the current month" changes at midnight
  Eastern. This ships as its own small PR below the requests code.

## Non-goals

- Approvals, statuses beyond `completed`, or rules about who may complete a
  request.
- Totals across months, budget limits, or comparing requested with spent.
- File or image attachments in the description (Lexxy's uploads are turned
  off; Active Storage uploads can come later).
- Changing the Admin pages or the sidebar.

## Anti-goals

- Money is never a float: the form posts dollars as a string, and
  `BudgetRequest#amount=` turns it into integer cents (it rejects fractions of
  a cent). The month total is a sum of `amount_cents`.
- A non-member must not learn that a budget or request exists: every lookup
  goes through `Current.user.budgets`, so anything else is a 404.
- A description must not be able to run script or embed outside content when
  it's shown to the other members (see "Rendering descriptions").

## Approaches

Where the page lives:

1. **A nested resource, `/budgets/:budget_id/requests?month=2026-12`
   (chosen).** `Budgets::RequestsController` with the standard actions, so it
   follows the "RESTful only" rule. The budget's own page (`/budgets/:id`)
   stays, with a Requests tile that links to it.
2. **Render the requests in `BudgetsController#show`.** One URL, but then
   new/edit/delete still need a nested controller, and the budget page can't
   grow other sections without reshuffling.
3. **A month as its own resource (`/budgets/:id/months/2026-12`).** Reads
   nicely but there's no month table, and it would make new/edit routes
   awkward (`/budgets/1/months/2026-12/requests/new`).

How to add and edit:

1. **Separate New and Edit pages (chosen).** Room for the rich-text editor,
   works without JavaScript beyond Lexxy, and errors re-render the page like
   every other form in the app.
2. **A dialog or sheet over the list.** Faster for quick edits, but the
   editor is cramped in a dialog and validation errors need Turbo Frame
   plumbing.

The user approved option 1 for both, and asked for delete to be included.
They chose that **any member of the budget** can add, edit and delete any
request in it. After the first prototype they asked for: a way to pick a
month directly, a filter by requester, and a link from the budget's page to
its requests with a clear "you are here" on the requests page.

## Design

### Routes

```ruby
resources :budgets, only: :show do
  resources :requests, only: %i[index new create edit update destroy], module: :budgets do
    resource :completion, only: %i[create destroy], module: :requests
  end
end
```

- `GET /budgets/:budget_id/requests?month=YYYY-MM`: the month's list.
- `GET /budgets/:budget_id/requests/new?month=YYYY-MM`: the form, with the
  month preselected.
- `GET /budgets/:budget_id/requests?month=YYYY-MM&requested_by=<user id>`:
  filtered to one member's requests.
- `POST`/`DELETE /budgets/:budget_id/requests/:request_id/completion`: mark
  a request complete or not complete from the list
  (`Budgets::Requests::CompletionsController`; see "Marking complete from the
  list").
- `GET /budgets/:id` (`BudgetsController#show`): the budget's page, as today,
  now with a Requests tile (see below). The dashboard tile still links here.

### Controller `Budgets::RequestsController < SignedInController`

- `before_action` finds the budget with `Current.user.budgets.find(params[:budget_id])`
  and the request with `@budget.requests.find(params[:id])`. Anything else is
  a 404.
- `month` param: `YYYY-MM`, parsed with `Date.strptime`. Missing, invalid or
  outside the window means the current month (`Date.current.beginning_of_month`).
- The window is one place in code (for example `BudgetRequest.visible_months`,
  oldest first): 6 months before the current month through the next month.
  `create` and `update` reject a month outside it ("Month must be between June
  2026 and January 2027"), except that `update` keeps a request's existing
  month even if it has since left the window.
- `index`: the month's requests ordered by `created_at`, `id`, with
  `requested_by` and the description preloaded (`with_rich_text_description`).
  `requested_by` filters to that user if they're a member of the budget
  (looked up among `@budget.users`); any other value means everyone. The
  filter lists the budget's current members only.
- `create`: permits `title`, `amount`, `month`, `description` (and nothing
  else). `requested_by` is `Current.user`. On success, redirect to that
  month's list with `success: "Added <title>"`. On failure, re-render New
  with `:unprocessable_content`.
- `update`: also permits `completed`. Success redirects to the request's
  month with `success: "Saved <title>"`.
- `destroy`: redirects to the request's month with `success: "Deleted <title>"`.
- The form's month field posts `YYYY-MM`; the controller turns it into the
  1st of that month before assigning (the model also normalizes it).

### Breadcrumbs

- `Components::Page` gets an optional `breadcrumbs:` argument,
  `[[label, href], ..., [current_label]]`, rendered with RubyUI's
  `Breadcrumb` (added with `bin/rails g ruby_ui:component Breadcrumb`) just
  above the `<h1>`. The last item is the current page (`aria-current="page"`).
- Budget page: Dashboard › Household. Requests: Dashboard › Household ›
  Requests. New/Edit: Dashboard › Household › Requests › Add a request /
  Edit request, where Requests links to the request's month.

### Budget page (`Views::Budgets::Show`)

- `Components::Page` titled with the budget's name, `width: :table`.
- A grid of section tiles (only Requests for now), styled like the
  dashboard's budget tiles: receipt icon, "Requests", one line on what it is,
  and "<n> requests in December 2026" with this month's total. The whole tile
  links to the requests page.

### Requests page (`Views::Budgets::Requests::Index`)

- `Components::Page` titled "Requests", `width: :table`, with breadcrumbs.
- A toolbar row: on the left, ‹ and › icon links (`aria-label` "Previous
  month: November 2026"/"Next month: …") around the month as a
  `DropdownMenu` trigger: an outline button with a calendar icon, the month
  in semibold and a muted chevron (`Lucide::Calendar`, "December 2026", `Lucide::ChevronDown`), styled like the
  requester filter next to it. (The first design showed the month as a large
  heading with a small chevron; the user found the chevron looked off and
  chose this from https://claude.ai/artifact/8jRVsdzWCFUqmcAGaQ65t8.) The menu lists the 8 months in
  the window, newest first, the current month marked with a "This month"
  badge; each is a link. At the ends of the window the arrow is shown
  disabled (not a link). Next, a "Requested by: Everyone ⌄" `DropdownMenu`
  with Everyone, a separator, then each member by full name, the selected
  one checked. Month links keep the requester filter and filter links keep
  the month. On the right, an "Add request" primary link (to New, with the
  month).
- A card listing the month's requests. Each row shows the title (with a
  "Completed" badge when done), a one-line plain-text preview of the
  description (`description.to_plain_text`, truncated), "Requested by
  <first name>" (or "a former member" when the requester was removed), the
  amount right-aligned as `$1,200.00`, and an Edit link.
- The card's footer shows the month's total of the listed requests ("Total
  for December 2026", or "Morgan's total for December 2026" when filtered).
- An empty month shows `Components::EmptyState` (icon `:receipt`, "No
  requests for December 2026", one line on adding one, with an "Add request"
  button). A filtered month with nothing shows "No requests from Morgan
  Member in January 2027" with a "Show everyone" button.

### Marking complete from the list

Added after the first design was approved, at the user's request ("I should
be able to mark it complete from the list page"). Approved design
(screenshots): https://claude.ai/artifact/JXZ3QapcXcQhxzV6QZNy39

- Each row starts with a round icon button: `Lucide::Circle` (muted) when the
  request is open, `Lucide::CircleCheck` (success colour) when it's complete.
  Its `aria-label` names the action and the request ("Mark Holiday gifts
  complete" / "Mark Holiday gifts not complete"), and its `title` tooltip
  says "Mark complete" / "Mark not complete". No `aria-pressed`: the label
  already says what a click does. A completed request's
  title is also struck through and muted, next to its "Completed" badge.
- The button is a one-button `RailsForm`: `POST` to the completion to mark it
  complete, `DELETE` to undo. It works without JavaScript.
- `Budgets::Requests::CompletionsController` finds the budget through
  `Current.user.budgets` (non-members get a 404) and the request through
  `@budget.requests`; any member can mark any request, as with editing. It
  saves through validations (the month doesn't change, so a request whose
  month has left the window still saves) and redirects to the request's
  month, keeping the `requested_by` filter, which the form passes in its
  action's query string along with the month (so the redirect lands on the
  same URL). A request whose month has left the window lands on the current
  month, as after editing it. No flash: the row itself changes.
- Not changed: completed requests still count in the month total and keep
  their place in the list. The Completed checkbox on the Edit page stays.

### New and Edit pages (`Views::Budgets::Requests::New`, `Edit`)

- `Components::Page`, `width: :form`, with breadcrumbs (see above) and a
  Cancel link back to the month's list.
- One card with a `RailsForm`:
  - **Title**: text input, required, max 200.
  - **Amount**: text input with a `$` prefix, `inputmode="decimal"`,
    required, showing the stored amount as `1200.00`.
  - **Month**: a `NativeSelect` of the 8 months in the window (plus the
    request's own month on Edit, if it has left the window).
  - **Description**: a `<lexxy-editor>` with `attachments="false"` and
    `tables="false"`, labelled "Description (optional)".
  - **Completed** checkbox: Edit only.
  - Each field shows its server-side error in a `FormFieldError`.
- Edit adds a "Delete request" destructive button that opens an
  `AlertDialog` ("Delete <title>?"), with the confirm button in its own
  DELETE `RailsForm` (as in `app/views/admin/users/index.rb`).

### Lexxy setup

- `config/importmap.rb`: `pin "lexxy", to: "lexxy.js"`;
  `app/javascript/application.js`: `import "lexxy"`. No Active Storage pin,
  because attachments are off.
- `stylesheet_link_tag "lexxy"` in the head, before the app stylesheet, so
  the app's styles win. The editor's colors are mapped to the theme
  variables (`--foreground`, `--muted-foreground`, `--muted`, `--border`, the `--brand` colors and `--ring`, on a transparent canvas) so it works in dark mode. The element carries `class="lexxy-content"`, as Lexxy's own helper adds, because Lexxy's content styles (lists, headings, quotes) are scoped to that class.

### Rendering descriptions

Lexxy widens Action Text's allow-list at boot (adds `embed`, `video`,
`audio`, `source`, tables, and the `style` attribute). The requests page only
shows a plain-text preview (`to_plain_text`), so no description HTML is
rendered in this work. The Edit page passes the stored HTML to the editor
in an escaped attribute; Lexxy parses it in an inert `DOMParser` document
and keeps only the node types it knows, so it is never page HTML. Whoever first renders description HTML must narrow
the allow-list first (at least drop `embed` and `style`).

### Tests

- `test/controllers/budgets/requests_controller_test.rb`: members see the
  month's requests and total; the month param switches months and an invalid
  one, or one outside the window, falls back to the current month; a month outside the window is rejected on create; non-members get 404 for every action;
  create sets `requested_by` and converts dollars to cents; invalid input
  re-renders with errors; update changes fields including `completed`;
  destroy removes it; a request from another budget is a 404; `requested_by`
  can't be set through params.
- Requests controller: `requested_by` filters to a member, and a non-member
  or unknown id shows everyone.
- `test/controllers/budgets_controller_test.rb`: show renders the Requests
  tile with this month's count and total, and links to the requests page.
- `test/components/page_test.rb` (or the views' tests): breadcrumbs render
  with the last item as the current page.
- `test/system/budget_requests_test.rb`: add a request with a description
  through Lexxy, edit it, move between months, delete it.
- Update `test/routing/routes_test.rb` expectations if needed.

### Docs

- Root `CLAUDE.md`, "Project state": the requests page, its routes, the
  Lexxy setup now being done, and the any-member rule.
- `app/components/CLAUDE.md`: the empty state's new use; how to use the
  Lexxy editor in a form.

## Left to the builder

- Fixture additions (for example a request with a long description and a
  completed one in December), names of tests.
- The exact wording of captions and the empty state, within the design
  approved in the prototype.
- Where exactly the window's code lives.
