# Budget requests model

Date: 2026-12-08
Issue: #61

## Intent

A budget needs a list of things people want to spend money on in a given
month. A **budget request** is one of those: a title, a rich-text description,
a dollar amount and the month it's for. It is marked complete or incomplete.
Nobody approves it. This issue adds only the model and its database tables,
so later UI work has something to build on.

## Goals

- `BudgetRequest` belongs to a `Budget`, which has many of them
  (`budget.requests`).
- Each request is for one month (a year and a month).
- Fields:
  - **title**: required.
  - **description**: rich text (Action Text, edited with Lexxy later). Optional.
  - **amount**: in dollars and cents, required, greater than zero.
  - **completed**: a boolean, `false` by default.
  - **requested_by**: the user who created the request.
- Action Text and Active Storage tables are installed, because the rich-text
  description needs them.
- The `lexxy` gem is added (`~> 1.0`). The issue names it as the editor.
  It isn't inert: at boot it patches the Action Text form helpers and widens
  Action Text's sanitizer allow-list (for example the `embed` and `table`
  tags and the `style` attribute). Nothing renders rich text yet, so this has
  no effect until the first view that does, which should review it.

## Non-goals

- No UI: no routes, controllers, views, or editor JavaScript and CSS. The
  Lexxy importmap pin (`pin "lexxy"`, `import "lexxy"`) and stylesheet come
  with the first form that edits a request.
- No approval workflow or statuses beyond complete and incomplete.
- No separate table for months (see Approaches).
- No rules about who may create or complete a request. Those belong to the
  controllers that will come with the UI.

## Anti-goals

- Amounts must never be stored as floats. Rounding errors in money are not
  acceptable.
- Removing a user must not delete or block deleting the budget requests they
  made. Today, removing a user keeps their budgets, and their requests should
  stay too.

## Approaches

How to store the month:

1. **A `month` date column, always the 1st of the month (chosen).** It is one
   column, sorts and filters by range natively (for example "this month" or
   "the last 12 months"), and can be indexed with the budget.
2. **`year` and `month` integer columns.** This matches the issue's wording
   word for word, but sorting and ranges that cross a year boundary need two
   columns everywhere.
3. **A `budget_months` table** with requests belonging to a month. This only
   pays off if a month gets its own data (planned income, notes, closing a
   month). Nothing needs that yet, and option 1 can move to it later.

The user picked option 1. They also chose to record the requester
(`requested_by`), which the issue didn't mention.

## Design

### Table `budget_requests`

| Column | Type | Notes |
|---|---|---|
| `budget_id` | integer, FK to `budgets` | not null |
| `requested_by_id` | integer, FK to `users` | nullable, `on_delete: :nullify` |
| `month` | date | not null, always the 1st of a month |
| `title` | string | not null |
| `amount_cents` | integer | not null |
| `completed` | boolean | not null, default `false` |
| timestamps | | |

Index: `[budget_id, month]`, for listing a budget's requests for a month.
Also an index on `requested_by_id`.

The description is stored by Action Text (`action_text_rich_texts`), not as a
column.

### Model `BudgetRequest`

- `belongs_to :budget`
- `belongs_to :requested_by, class_name: "User", optional: true`. It's
  optional only so the request survives when that user is removed. On create,
  and whenever the requester changes, validate that it's present (removing a
  user nulls it in the database, which skips validations). On create, and whenever the budget or the
  requester changes, validate that the requester is a member of the budget.
- `has_rich_text :description`
- `normalizes :title` with `squish`. `normalizes :month` with
  `beginning_of_month`, so any day in the month is stored as the 1st.
- Validations: `title` present and at most 200 characters; `month` present;
  `amount_cents` an integer greater than 0.
- An `amount` reader and writer in dollars that convert to and from
  `amount_cents` with `BigDecimal` (for example `amount = "12.34"` stores
  `1234`), so forms can work in dollars later. A writer value with fractions
  of a cent (`"12.345"`) is a validation error, not silently rounded.

### Associations on existing models

- `Budget`: `has_many :requests, class_name: "BudgetRequest", inverse_of: :budget, dependent: :destroy`.
- `User`: `has_many :budget_requests, foreign_key: :requested_by_id, inverse_of: :requested_by, dependent: :nullify`.

### Setup

- Active Storage and Action Text migrations (their tables only).
  `bin/rails action_text:install` also adds Trix JavaScript and CSS, which
  Lexxy replaces, so copy only the migrations
  (`bin/rails active_storage:install`, then
  `bin/rails action_text:install:migrations` or the equivalent).
- `gem "lexxy", "~> 1.0"` in the `Gemfile`.

### Tests

- `test/models/budget_request_test.rb`: validations, month normalization,
  the dollar to cents conversion, the requester must be a budget member, the
  rich-text description saves, destroying a budget destroys its requests, and
  a request can still be updated after its requester is removed.
- `test/models/user_test.rb`: removing a user keeps their requests, with
  `requested_by` set to `nil`.
- Fixtures in `test/fixtures/budget_requests.yml` for `budgets(:household)`.

### Docs

- Root `CLAUDE.md`, "Project state": the new model, `budget.requests`, and the
  `amount_cents` convention.
- `test/CLAUDE.md`: the new fixtures.

## Left to the builder

- The exact names of fixtures and test cases.
- How the install migrations are copied, as long as no Trix JavaScript or CSS
  is added.
