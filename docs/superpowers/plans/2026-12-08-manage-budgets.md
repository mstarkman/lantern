# Manage Budgets Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An app-admin-only Manage budgets page: create and rename budgets, add people, switch them between member and budget admin, and remove them.

**Architecture:** `Admin::BudgetsController` (index/create/edit/update) and a nested `Admin::Budgets::MembershipsController` (create/update/destroy), both under `Admin::BaseController`. Phlex views built from RubyUI. A model guard on `BudgetMembership` keeps at least one budget admin.

**Tech Stack:** Rails 8.1, Phlex + RubyUI (`NativeSelect`, `Checkbox` added with the generator), Minitest with fixtures.

**Spec:** `docs/superpowers/specs/2026-12-08-manage-budgets-design.md`

## Global Constraints

- Routes are RESTful only: `resources :budgets, only: %i[index create edit update]` with nested `resources :memberships, only: %i[create update destroy], module: :budgets`, inside `namespace :admin`.
- Non-admins get a 404 on every action (inherit `Admin::BaseController`).
- `access_level` is permitted only in `Admin::Budgets::MembershipsController`, and only `"normal"` or `"admin"`.
- On Manage budgets, the last admin membership of a budget can't be demoted or removed. Removing a user (Manage users) or destroying a budget is exempt (`destroyed_by_association`); budgets left with no admin get a "No admin" badge on the Manage budgets list.
- Every view starts with `Components::Page.new(title:, width: :table)`. Every form is `RailsForm`. Every `FormField` wrapping an `Input` renders a `FormFieldError`.
- Flash keys: `success:` for changes made, `warning:` when nothing changed (already a member), `error:` for refused ones.
- Branch: `manage-budgets`, stacked on `manage-budgets-design`. Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Run `bin/rubocop` and the touched tests before each commit.
- Page titles: `"Manage budgets · Lantern"` and `"<Budget name> · Manage budgets · Lantern"`.

## Review Focus

- Demoting or removing the **last** budget admin via a hand-crafted request: refused with an `error:` toast, not a 500 (Task 1 guard + Task 3 tests).
- Removing a **user** who is the only admin of a budget must still work (Task 1 test: `destroyed_by_association` skips the guard).
- Adding a user who is already a member (double submit): no new row, a `warning:` toast (Task 3 test); a race past the validation hits the unique index, and `RecordNotUnique` is rescued to the same toast.
- Creating a budget with a blank name or an unknown `user_id`: 422 with the form re-rendered and the error shown under its field (Task 2 test).
- A membership id from a **different** budget in the URL: 404, because memberships are found through `@budget.memberships` (Task 3 test).

---

### Task 1: Last-admin guard on `BudgetMembership`

**Files:**
- Modify: `app/models/budget_membership.rb`
- Test: `test/models/budget_membership_test.rb`

**Interfaces:**
- Produces: `BudgetMembership#last_admin? -> Boolean` (`admin?` and no other admin membership exists for its budget; used by the view). Updating `access_level` away from admin on the last admin adds `errors[:base]` "A budget needs at least one admin." and `save` returns false. `destroy` on the last admin returns false with the same error, unless `destroyed_by_association` is set.

- [ ] **Step 1: Write failing tests** in `test/models/budget_membership_test.rb`:
  - `"the last admin can't be made normal"`: `budget_memberships(:vacation_fund_admin).update(access_level: :normal)` is false; error base includes "A budget needs at least one admin."; reload still admin.
  - `"an admin can be made normal when another admin exists"`: promote `household_member` to admin, then `household_admin.update(access_level: :normal)` is true.
  - `"the last admin can't be removed"`: `destroy` returns false, membership still exists.
  - `"removing a user who is a budget's only admin still removes their memberships"`: `users(:admin).destroy!` succeeds; `BudgetMembership.where(user: users(:admin))` is empty.
  - `"destroying a budget removes its last admin"`: `budgets(:vacation_fund).destroy!` succeeds.
  - `"last_admin?"`: true for `vacation_fund_admin`, false for `household_member`.
- [ ] **Step 2:** Run `bin/rails test test/models/budget_membership_test.rb`; expect the new tests to fail.
- [ ] **Step 3:** Implement one private predicate, `no_other_admin?` (`budget.memberships.admin.where.not(id:).none?`). Then:
  - `last_admin?`: `admin? && no_other_admin?`.
  - `validate :keeps_an_admin, on: :update`: adds the error when `access_level_changed?(from: "admin") && no_other_admin?`.
  - `before_destroy :keep_an_admin, unless: :destroyed_by_association`: when `access_level_in_database == "admin" && no_other_admin?`, adds the error and `throw :abort`.
  - Update the class comment: access_level is changed only by a budget admin or an app admin.
- [ ] **Step 4:** Run the file; expect all pass. Also run `bin/rails test test/models`.
- [ ] **Step 5:** Commit.

### Task 2: Manage budgets index, create, edit (rename), sidebar link

**Files:**
- Modify: `config/routes.rb`, `app/components/app_sidebar.rb`
- Create: `app/controllers/admin/budgets_controller.rb`, `app/views/admin/budgets/index.rb`, `app/views/admin/budgets/edit.rb`
- Generate: `bin/rails g ruby_ui:component NativeSelect Checkbox` (then `bin/rubocop -a`)
- Test: `test/controllers/admin/budgets_controller_test.rb`, `test/components/app_sidebar_test.rb`

**Interfaces:**
- Produces: `admin_budgets_path`, `edit_admin_budget_path(budget)`, `admin_budget_path(budget)`. `Views::Admin::Budgets::Index.new(budgets:, budget: Budget.new, user_id: nil)` and `Views::Admin::Budgets::Edit.new(budget:, membership: BudgetMembership.new)` (Task 3 fills in the members section of Edit).
- Params: create takes `name`, `user_id`; update takes `name` (flat params, like `Admin::UsersController`).

- [ ] **Step 1: Write failing controller tests:**
  - signed-out → redirect to sign-in; `users(:member)` gets 404 on index, create, edit, update.
  - index: title "Manage budgets · Lantern"; rows (`tr[data-budget-id]`) "Household" and "Vacation fund" in name order (case-insensitive) with member counts "2" and "1"; each links to `edit_admin_budget_path`; no "No admin" badge; the create form has `input[name=name]` and `select[name=user_id]` with the signed-in admin's option `selected`.
  - index after `users(:admin).destroy!` (sign in as a second admin made with `User.create!` with `admin: true`, a first and last name, and a password meeting the rules): both rows show "No admin" (household keeps only `member`, who is normal) and vacation_fund's count is "0". Check the empty state with `budgets.empty?`, not `size`, because the grouped relation's `size` is a Hash.
  - create with `name: "Groceries", user_id: users(:member).id`: `Budget.count` +1, the new budget has one admin membership for `member`; redirect to its edit page; flash success "Created Groceries".
  - create with blank name: 422, no budget, `FormFieldError` shows "Name can't be blank".
  - create with an unknown `user_id`: 422, no budget, "A budget needs at least one member." in the `FormFieldError` under First member.
  - edit: title "Household · Manage budgets · Lantern"; rename form with the current name.
  - update `name: "Home"`: redirect to edit, flash "Saved Home". Blank: 422 with "Name can't be blank", and the title is still "Household · Manage budgets · Lantern".
  - Sidebar (`app_sidebar_test.rb`): admins get a link to `admin_budgets_path` "Manage budgets" in the desktop footer; members get none.
- [ ] **Step 2:** Run `bin/rails test test/controllers/admin/budgets_controller_test.rb`; expect failures.
- [ ] **Step 3:** Add routes (Global Constraints), the generated components, the controller and views.
  - `create`: `user = User.find_by(id: params[:user_id])`; build `memberships.build(user:, access_level: :admin)` only if `user`, so `has_a_member` supplies the base error otherwise.
  - Index: "New budget" card (Name `Input` + `FormFieldError` for `:name`; First member `NativeSelect` over `User.for_admin_list` by `full_name` + `FormFieldError` for `errors.full_messages_for(:base)`; Create button), then a `Table` (Name with a `Badge(variant: :destructive)` "No admin" when the admin count is 0, Members, Edit link), or a "No budgets yet" line when empty.
  - Counts in one query: `Budget.ordered_by_name.left_joins(:memberships).group(:id).select("budgets.*, COUNT(budget_memberships.id) AS members_count, COUNT(CASE WHEN budget_memberships.access_level = 'admin' THEN 1 END) AS admins_count")`.
  - Edit: "Budget name" card with the rename form; title and heading from `name_in_database`.
  - Sidebar: "Manage budgets" (`Lucide::Wallet`) after Manage users, admins only; update the header comment of `app_sidebar.rb`.
- [ ] **Step 4:** Run the tests plus `bin/rails test test/routing`; expect pass.
- [ ] **Step 5:** Commit.

### Task 3: Members on the edit page

**Files:**
- Modify: `config/routes.rb` (nested memberships), `app/views/admin/budgets/edit.rb`, `app/controllers/admin/budgets_controller.rb` (edit passes members)
- Create: `app/controllers/admin/budgets/memberships_controller.rb`
- Test: `test/controllers/admin/budgets/memberships_controller_test.rb`, `test/controllers/admin/budgets_controller_test.rb`, `test/system/manage_budgets_test.rb`

**Interfaces:**
- Consumes: Task 1's guard and error message; Task 2's routes and `Edit` view.
- Produces: `admin_budget_memberships_path(budget)` (POST `user_id`, `admin` = "1"), `admin_budget_membership_path(budget, membership)` (PATCH `access_level`, DELETE).

- [ ] **Step 1: Write failing tests:**
  - Controller: `users(:member)` gets 404 on create/update/destroy.
  - create `user_id: users(:invitee).id, admin: "1"` on household → membership admin; redirect to edit; flash "Added invitee@example.com as an admin". Without `admin` → normal, flash "Added … as a member".
  - create with an unknown `user_id` → no new row; `error:` "Choose someone to add".
  - create for an existing member → no new row; redirect with `warning:` "Morgan Member is already a member".
  - update `household_member` to `"admin"` → admin; flash "Morgan Member is now an admin". `"owner"` → not changed, error toast.
  - update `vacation_fund_admin` to `"normal"` → still admin; error flash "A budget needs at least one admin."
  - destroy `household_member` → removed; flash "Removed Morgan Member". Destroy `vacation_fund_admin` → kept, error flash.
  - PATCH `admin_budget_membership_path(budgets(:vacation_fund), budget_memberships(:household_member))` → 404.
  - Edit page: rows per member (`tr[data-membership-id]`), "Admin" badge on admins, "Make admin"/"Make member" buttons, no "Make member" or Remove for `vacation_fund_admin` (last admin); the add form lists only non-members (`invitee`, and `member` on vacation_fund); when nobody is left, the text "Everyone is already a member of this budget."
  - System test: sign in as admin, create "Groceries" with yourself as first member, add Morgan Member, make them admin, remove them (through the AlertDialog), seeing each success toast.
- [ ] **Step 2:** Run them; expect failures.
- [ ] **Step 3:** Implement. Find the budget with `Budget.find(params[:budget_id])` and memberships with `@budget.memberships.find(params[:id])`. Add with `User.find_by(id: params[:user_id])`; rescue `ActiveRecord::RecordNotUnique` on save as "already a member". Map the `admin` checkbox to `access_level`. Update reads `params.require(:access_level)` (a missing param is a 400) and permits only `access_level` and rejects unknown values via the enum validation (rescue nothing; the enum `validate: true` makes `update` return false). Edit view: members table (Name/email, Email, Role, actions), Remove in `AlertDialog` per `app/components/CLAUDE.md`, an "Add a person" card with `NativeSelect` + `Checkbox` "Budget admin". Hide demote/remove when `membership.last_admin?`.
- [ ] **Step 4:** Run `bin/rails test` and `bin/rails test:system`; expect pass.
- [ ] **Step 5:** Commit.

### Task 4: Docs and final checks

**Files:**
- Modify: `CLAUDE.md` ("Project state": routes, pages, the last-admin rule, the sidebar menu sentence), `app/components/CLAUDE.md` (sidebar menu now lists Manage budgets), `test/CLAUDE.md` only if fixtures changed.

- [ ] **Step 1:** Update the docs.
- [ ] **Step 2:** Run `bin/rubocop`, `bin/rails test`, `bin/rails test:system`, `bin/brakeman --no-pager`, `bin/bundler-audit`; all clean.
- [ ] **Step 3:** Commit.
