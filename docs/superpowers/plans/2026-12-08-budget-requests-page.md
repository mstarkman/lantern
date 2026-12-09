# Budget Requests Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

Design approved: https://claude.ai/artifact/BEc2GHxk7wEVB5LrA3GH2r
Design approved (Task 7, marking complete from the list): https://claude.ai/artifact/JXZ3QapcXcQhxzV6QZNy39

**Goal:** Each budget gets a Requests page for one month at a time (8-month window), with a month menu, a requester filter, and add/edit/delete of requests; the app runs in US Eastern time.

**Architecture:** A nested `Budgets::RequestsController` (index/new/create/edit/update/destroy) under `resources :budgets, only: :show`. Budgets are always found through `Current.user.budgets`. The month window lives on `BudgetRequest`. Phlex views from RubyUI, the Lexxy editor for the description, and breadcrumbs added to `Components::Page`.

**Tech Stack:** Rails 8.1, Phlex + RubyUI (`Breadcrumb` added with the generator; `DropdownMenu`, `NativeSelect`, `Checkbox`, `AlertDialog` already present), Lexxy 1.0.4 via importmap, Minitest with fixtures.

**Spec:** `docs/superpowers/specs/2026-12-08-budget-requests-page-design.md`

**Prototype:** the approved prototype is in `git stash list` as `design-prototype budget-requests-page`. Read it with `git stash show -p --include-untracked stash@{N}` and copy from it where it fits. Never `git stash pop` or `apply` it.

## Global Constraints

- Branches (a stack): `budget-requests-page-design` (spec + this plan, base `main`) → `us-eastern-time-zone` (Task 1) → `budget-requests-page` (Tasks 2–6).
- `config.time_zone = "Eastern Time (US & Canada)"`. "Today" and "this month" always come from `Date.current`, never `Date.today`.
- The window: the 6 months before the current month through the next month, 8 months, oldest first. A `month` param that is missing, invalid or outside the window means the current month.
- Any member of the budget can add, edit and delete any request in it. Non-members get a 404 on every action.
- Permitted params: `title`, `amount`, `month`, `description`, plus `completed` on update only. Never `requested_by`, `requested_by_id` or `budget_id`. `requested_by` is `Current.user` on create.
- Money is never a float: amounts go through `BudgetRequest#amount=`; totals sum `amount_cents`; display with `ActiveSupport::NumberHelper.number_to_currency` on a `BigDecimal`.
- Flash: `success: "Added <title>"`, `"Saved <title>"`, `"Deleted <title>"`, each redirecting to `budget_requests_path(budget, month: "YYYY-MM")` for the request's month.
- Page titles: `"<Budget> · Lantern"`, `"Requests · <Budget> · Lantern"`, `"Add a request · <Budget> · Lantern"`, `"<Request title> · <Budget> · Lantern"`.
- No description HTML is rendered outside the editor; the list uses `description.to_plain_text`.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Run `bin/rubocop` and the touched tests before each commit.

## Notes for implementers (written for Sonnet-class models)

Follow these exactly; they are things the prototype already ran into.

- **Find the prototype:** `git stash list | rg "design-prototype budget-requests-page"` gives `stash@{N}`. Read one file with `git show 'stash@{N}^3:app/views/budgets/requests/index.rb'` (untracked files live in the `^3` parent) or a tracked file's change with `git diff 'stash@{N}^1' 'stash@{N}' -- config/routes.rb`. Copy code from it, but drop every `# PROTOTYPE` comment and write a real class comment.
- **Git:** work only on the branch named in your task, in the main checkout. No worktrees, no `git stash pop/apply`, no rebase, no push, no PRs.
- **Phlex:** inside a Phlex view `format(...)` is not `Kernel#format` (it raises `ArgumentError`). Format money with `ActiveSupport::NumberHelper.number_to_currency(big_decimal)` and the edit form's amount with `ActiveSupport::NumberHelper.number_to_rounded(amount, precision: 2)`.
- **Lexxy element:** render it with `tag(:"lexxy-editor", id: "description", name: "budget_request[description]", value: html, attachments: "false", tables: "false", placeholder: "...")`. `html` is `request.description&.body&.to_html.to_s`.
- **NativeSelect** wraps its `<select>` in a `w-fit` div. To make it full width, wrap it: `div(class: "[&>div]:w-full") { NativeSelect(...) }`.
- **DropdownMenu:** follow `app/components/app_sidebar.rb#user_menu`. Items are `DropdownMenuItem(href: ...)` links.
- **Disabled arrow:** `Button(variant: :ghost, icon: true, disabled: true, aria_label: "Next month")`. The enabled one is `Link(href:, variant: :ghost, icon: true, aria_label: "Next month: January 2027")`.
- **Tests and dates:** fixtures are dated December 2026 and January 2027, so every controller, view and system test that depends on "this month" uses `travel_to Time.zone.local(2026, 12, 8, 12)` in `setup` (system tests: the server runs in the same process, so `travel_to` reaches it).
- **Signing in:** integration tests use `sign_in_as(users(:member))`; system tests use `sign_in_through_form "me@markstarkman.com"` and then `assert_no_current_path new_session_path` before visiting anything.
- **Lexxy in system tests:** type into the editor with `find("lexxy-editor [contenteditable]").click` then `.send_keys("...")`.
- **CSS:** after editing `app/assets/tailwind/application.css` or adding classes, run `bin/rails tailwindcss:build` before system tests.
- **Done means:** `bin/rubocop` has no offenses and `bin/rails test` has 0 failures and 0 errors before each commit (and `bin/rails test:system` in Task 6).

## Review Focus

- A request id from another budget in the URL: 404 (Task 5 test).
- `requested_by` set to a user who isn't a member of the budget, or to garbage: shows everyone, not an error (Task 4 test).
- Posting `budget_request[requested_by_id]` to create or update: ignored (Task 5 test).
- Posting a month outside the window: 422 with "Month must be between June 2026 and January 2027"; a malformed `month` becomes nil: 422 with "Month can't be blank" (Task 2 model test, Task 5 controller test). Editing a request whose month has since left the window and leaving the month alone still saves (Task 2 test).
- Around midnight Eastern on the 1st: "this month" follows Eastern time, not UTC (Task 1 test).

---

### Task 1: US Eastern time zone (branch `us-eastern-time-zone`)

**Files:**
- Modify: `config/application.rb` (replace the commented `config.time_zone` line)
- Test: `test/config/time_zone_test.rb`

- [ ] **Step 1: Write failing tests** in `Lantern::TimeZoneTest < ActiveSupport::TestCase`:
  - `"the app runs in US Eastern time"`: `assert_equal "Eastern Time (US & Canada)", Rails.application.config.time_zone` and `assert_equal "America/New_York", Time.zone.tzinfo.name`.
  - `"the date follows Eastern time, not UTC"`: `travel_to Time.utc(2027, 1, 1, 3)`, then `assert_equal Date.new(2026, 12, 31), Date.current`.
- [ ] **Step 2:** `bin/rails test test/config/time_zone_test.rb`. Expect FAIL.
- [ ] **Step 3:** Set `config.time_zone = "Eastern Time (US & Canada)"` with a one-line comment saying months and dates follow US Eastern.
- [ ] **Step 4:** `bin/rails test` passes (watch `test/models/user_test.rb`, which uses `Time.zone.parse`).
- [ ] **Step 5:** Add the time zone to the root `CLAUDE.md` "Stack" section and to `README.md` if it describes configuration. Commit.

### Task 2: The month window on `BudgetRequest`

**Files:**
- Modify: `app/models/budget_request.rb`
- Test: `test/models/budget_request_test.rb`
- Modify: `test/fixtures/budget_requests.yml`, `test/fixtures/action_text/rich_texts.yml`, `test/CLAUDE.md`

**Interfaces:**
- Produces: `BudgetRequest.visible_months(today = Date.current) -> Array<Date>`: the 1st of each of the 8 months from 6 before today's month through the next, oldest first. `BudgetRequest.month_in_window?(date) -> Boolean`.
- Validation: on create, and on update when `month` changes, `month` must be in `visible_months`; otherwise `errors.add(:month, "must be between #{first.strftime("%B %Y")} and #{last.strftime("%B %Y")}")`.

- [ ] **Step 1: Fixtures** (from the prototype): add `car_registration` (household, admin, 2026-12-01, "Car registration renewal", 8950, completed) and `holiday_gifts` (household, member, 2026-12-01, "Holiday gifts", 60000, with a description fixture: "Gifts for the family and a few friends. Aim to order online by the 15th so everything arrives in time."). Update the fixture list in `test/CLAUDE.md`. Run `bin/rails test` and fix any count-based assertions the new fixtures break.
- [ ] **Step 2: Write failing tests** (all inside `travel_to Time.zone.local(2026, 12, 8, 12)`):
  - `"visible_months is six months back through next month"`: `assert_equal (Date.new(2026, 6, 1)..Date.new(2027, 1, 1)).select { _1.day == 1 }, BudgetRequest.visible_months`, size 8.
  - `"a new request's month must be in the window"`: a new request for `2026-05-01` is invalid with `"Month must be between June 2026 and January 2027"`; `2027-01-15` is valid.
  - `"a request whose month left the window can still be edited"`: `budget_requests(:groceries)` (December 2026), `travel_to Time.zone.local(2027, 8, 1)`, then `update(title: "Food")` is true.
  - `"moving a request to a month outside the window is refused"`: `budget_requests(:groceries).update(month: Date.new(2027, 3, 1))` is false.
- [ ] **Step 3:** Implement. Existing model tests that create requests for fixed months need `travel_to` or months inside the window; fix them.
- [ ] **Step 4:** `bin/rails test test/models` passes.
- [ ] **Step 5:** Commit.

### Task 3: Breadcrumbs on `Components::Page`

**Files:**
- Generate: `bin/rails g ruby_ui:component Breadcrumb` (commit what it creates; `bin/rubocop -a`)
- Modify: `app/components/page.rb`
- Test: `test/components/page_test.rb` (modify)

**Interfaces:**
- Produces: `Components::Page.new(title:, width: :wide, breadcrumbs: nil)`, where `breadcrumbs` is `[[label, href], ..., [current_label]]`. It renders a RubyUI `Breadcrumb` above the `<h1>`; the last item is a `BreadcrumbPage` (`aria-current="page"`).

- [ ] **Step 1: Failing tests:** rendered with `breadcrumbs: [["Dashboard", "/dashboard"], ["Household"]]`, the page has `nav[aria-label=breadcrumb] a[href="/dashboard"]` with "Dashboard", and `[aria-current=page]` with "Household". Without `breadcrumbs:` there's no `nav[aria-label=breadcrumb]`.
- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement (from the prototype's `page.rb`).
- [ ] **Step 4:** Tests pass.
- [ ] **Step 5:** Commit.

### Task 4: Requests index and the budget page's Requests tile

**Files:**
- Create: `app/controllers/budgets/requests_controller.rb` (index only in this task), `app/views/budgets/requests/index.rb`
- Modify: `config/routes.rb` (`resources :budgets, only: :show do resources :requests, only: :index, module: :budgets end`; Task 5 adds the other actions), `app/controllers/budgets_controller.rb`, `app/views/budgets/show.rb`
- Test: `test/controllers/budgets/requests_controller_test.rb`, `test/controllers/budgets_controller_test.rb`

**Interfaces:**
- Consumes: `BudgetRequest.visible_months`, `Components::Page(breadcrumbs:)`.
- Produces: `Budgets::RequestsController` with `before_action :set_budget` (`Current.user.budgets.find(params[:budget_id])`), a private `selected_month -> Date` (parses `params[:month]` with `Date.strptime(_, "%Y-%m")`, falls back to `Date.current.beginning_of_month` if invalid or outside the window), and a private `month_param(date) -> "YYYY-MM"` used by later actions.
- Produces: `Views::Budgets::Requests::Index.new(budget:, month:, requests:, months:, members:, requester:)`.
- Produces: `Views::Budgets::Show.new(budget:, month:, count:, total_cents:)`, with breadcrumbs Dashboard › <budget> and a link tile (`data-section="requests"`) to `budget_requests_path(budget)`.

- [ ] **Step 1: Failing tests** (`travel_to Time.zone.local(2026, 12, 8, 12)` in `setup`; sign in as `member`):
  - Index with no month: shows "December 2026", the three December titles, "Total for December 2026" and "$1,139.50"; `[aria-current=page]` is "Requests".
  - `month=2027-01`: "Vacation deposit" and no "Groceries". `month=2026-06`: empty state titled "No requests for June 2026". `month=2026-05`, `month=garbage`: shows December.
  - Arrows: at `2027-01` the "Next month" control is a disabled button, not a link; at `2026-06` "Previous month" is disabled. The month menu has 8 links, January 2027 first, and "This month" next to December 2026.
  - `requested_by=<member id>`: Groceries and Holiday gifts, no Car registration, "Morgan's total for December 2026", "$1,050.00". Month links on that page keep `requested_by`.
  - `requested_by` with `users(:invitee).id` (not a member) or `abc`: everyone's requests.
  - `month=2027-01&requested_by=<member id>`: empty state "No requests from Morgan Member in January 2027" with a "Show everyone" link to `?month=2027-01`.
  - A request whose requester was removed shows "Requested by a former member" (`budget_requests(:groceries).update_column(:requested_by_id, nil)`).
  - Non-member (`vacation_fund` as `member`): 404.
  - Budgets show: the `[data-section=requests]` tile links to the requests page and has "Requests", "3 requests in December 2026" and "$1,139.50"; the existing non-member 404 test still passes.
- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement from the prototype's `index.rb`, `show.rb` and controllers. The member list for the filter is `@budget.users.order(:first_name, :last_name)`; the requests query preloads `:requested_by` and `with_rich_text_description`, ordered by `created_at, id`.
- [ ] **Step 4:** Tests pass, plus `bin/rails test test/routing`.
- [ ] **Step 5:** Commit.

### Task 5: New, create, edit, update, destroy with the Lexxy editor

**Files:**
- Modify: `app/controllers/budgets/requests_controller.rb`, `config/routes.rb` (all six actions)
- Create: `app/views/budgets/requests/form.rb` (`Views::Budgets::Requests::Form < Components::Base`), `new.rb`, `edit.rb`
- Modify: `config/importmap.rb` (`pin "lexxy", to: "lexxy.js"`), `app/javascript/application.js` (`import "lexxy"`), `app/components/layouts/base.rb` (`stylesheet_link_tag("lexxy", "data-turbo-track": "reload")` before the app stylesheet), `app/assets/tailwind/application.css` (the `lexxy-editor { --lexxy-color-*: var(--…) }` theme block from the prototype)
- Test: `test/controllers/budgets/requests_controller_test.rb`

**Interfaces:**
- Produces: `Views::Budgets::Requests::Form.new(budget:, request:, months:, amount_input: nil)`. `amount_input` is the posted amount string, shown again after a failed save.
- The form posts `budget_request[title]`, `[amount]`, `[month]` (`YYYY-MM`), `[description]` (a `<lexxy-editor attachments="false" tables="false">`), and `[completed]` (Edit only, a hidden `0` plus a checkbox `1`). Each field shows one error message in its `FormFieldError`; an `amount_cents` error is worded as "Amount …".

- [ ] **Step 1: Failing tests:**
  - New with `month=2027-01`: the month select has `2027-01` selected and 8 options; there's a `lexxy-editor[name="budget_request[description]"]`.
  - Create (`title: "Snow tires", amount: "640.50", month: "2026-12", description: "<p>Four tires</p>"`): +1 request, `amount_cents` 64050, `requested_by` is `member`, the description's plain text is "Four tires"; redirects to `?month=2026-12` with flash "Added Snow tires".
  - Create with `requested_by_id: users(:admin).id`: still `member`.
  - Create with `amount: "12.345"` and a blank title: 422, "Title can't be blank", "Amount can't have fractions of a cent", and the amount input's value is `12.345`.
  - Create with `month: "2026-05"`: 422, "Month must be between June 2026 and January 2027".
  - Edit `holiday_gifts`: the amount shows "600.00", a Completed checkbox, a "Delete request" dialog, and the breadcrumb's Requests link goes to `?month=2026-12`.
  - Update with `completed: "1", amount: "650"`: completed, 65000; redirects with "Saved Holiday gifts".
  - Destroy: -1 request, redirects to `?month=2026-12` with "Deleted Holiday gifts".
  - Edit/update/destroy `budget_requests(:groceries)` through `budget_requests_path(budgets(:vacation_fund), …)` as `admin`: 404. Every action as a non-member: 404.
- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement from the prototype. Turn the `month` param into a date with `Date.strptime(value, "%Y-%m")`; a malformed value becomes `nil`, so the model reports it.
- [ ] **Step 4:** Tests pass; `bin/importmap audit`.
- [ ] **Step 5:** Commit.

### Task 6: System test and docs

**Files:**
- Create: `test/system/budget_requests_test.rb`
- Modify: root `CLAUDE.md` (Project state: the requests page, its routes and the any-member rule; Lexxy is set up, and descriptions are shown only as plain text until the allow-list is narrowed), `app/components/CLAUDE.md` (breadcrumbs on `Components::Page`; using `<lexxy-editor>` in a form; the new empty states in "Current uses"), `README.md` if it lists features.

- [ ] **Step 1:** System test (`travel_to Time.zone.local(2026, 12, 8, 12)`, as `admin`): from the dashboard open Household, then Requests; pick November 2026 from the month menu and see its empty state; go back to December; filter to Morgan Member and see "Morgan's total"; add "Snow tires" for $640 with a description typed into the Lexxy editor and see "Added Snow tires" and the preview; edit it, tick Completed and see the badge; delete it through the dialog and see "Deleted Snow tires".
- [ ] **Step 2:** `bin/rails test:system` passes.
- [ ] **Step 3:** Update the docs.
- [ ] **Step 4:** `bin/rubocop`, `bin/rails test`, `bin/rails test:system`, `bin/brakeman --no-pager`, `bin/bundler-audit` all pass.
- [ ] **Step 5:** Commit.

### Task 7: Mark a request complete from the list (branch `requests-complete-from-list`)

Added after Tasks 1–6 shipped as their own PRs; built on top of Task 6.

**Files:**
- Modify: `config/routes.rb` (nested `resource :completion, only: %i[create destroy], module: :requests` under `resources :requests`), `app/views/budgets/requests/index.rb` (a `completion_toggle(request)` at the start of each row; struck-through title when completed), `test/system/budget_requests_test.rb`, root `CLAUDE.md` (the completion route), `README.md`.
- Create: `app/controllers/budgets/requests/completions_controller.rb`, `test/controllers/budgets/requests/completions_controller_test.rb`
- Modify (tests): `test/controllers/budgets/requests_controller_test.rb` (the toggle on the index)

**Interfaces:**
- Produces: `budget_request_completion_path(budget, request, month: "YYYY-MM", requested_by: id_or_nil)`; `Budgets::Requests::CompletionsController#create` sets `completed: true`, `#destroy` sets `completed: false`, both `redirect_to budget_requests_path(budget, month: "YYYY-MM", requested_by:)`.

- [ ] **Step 1:** Controller tests (`travel_to Time.zone.local(2026, 12, 8, 12)`, signed in as `member`): create marks `holiday_gifts` complete and redirects to `budget_requests_path(household, month: "2026-12")`; destroy marks `car_registration` not complete; `requested_by` is carried into the redirect; a budget the user isn't a member of is a 404 for both; a request from another budget is a 404 (sign in as `admin`, a member of both budgets, and use `vacation_fund`'s URL with a household request); an unknown request id is a 404; a request whose month has left the window (move it with `update_column`) can still be marked. Index tests: an open request renders a POST form with a button labelled "Mark Holiday gifts complete"; a completed one renders a DELETE form labelled "Mark Car registration renewal not complete"; neither has `aria-pressed`; the form action carries the month and, when filtered, `requested_by`.
- [ ] **Step 2:** Run them and see them fail.
- [ ] **Step 3:** Add the route, the controller and `completion_toggle` (copy from the `design-prototype requests-complete-from-list` stash; read it with `git stash show -p --include-untracked`, never pop or apply it).
- [ ] **Step 4:** In the system test, mark a request complete from the list and see the "Completed" badge in its row, then undo it and see the badge go.
- [ ] **Step 5:** Update root `CLAUDE.md` and `README.md`; run `bin/rubocop`, `bin/rails test`, `bin/rails test:system`, `bin/brakeman --no-pager`, `bin/bundler-audit`; commit.

