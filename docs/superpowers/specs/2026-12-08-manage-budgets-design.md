# Manage budgets (admin)

Date: 2026-12-08

## Intent

Budgets can only be made from the console today. App admins (`User#admin`)
need a page to set budgets up and decide who can use them: create a budget,
rename it, add people to it, choose whether each person is a normal member or
an admin of that budget, and take someone off a budget.

## Goals

- A **Manage budgets** page at `/admin/budgets`, for app admins only,
  linked from the sidebar's user menu under Manage users.
- Create a budget with a name and a first member, who becomes its budget
  admin.
- Rename a budget.
- Add a person to a budget as a normal member or a budget admin.
- Switch a member between normal and admin.
- Remove a person from a budget, after a confirmation.

## Non-goals

- Deleting a budget. It would delete every request in it, which can't be
  undone. The user chose to leave it out.
- Letting budget admins (as opposed to app admins) manage their own budget's
  members. This page is for app admins only.
- Inviting new people from this page. People are invited on Manage users
  first, then added here.

## Anti-goals

- On Manage budgets, the last budget admin of a budget can't be switched to
  normal or removed from it. Two things are exempt: removing a user on Manage
  users, and destroying a whole budget. Either can leave a budget with no
  admin, so the Manage budgets list flags those budgets with a "No admin"
  badge.
- Non-admins must not learn the pages exist: they get a 404, like Manage users.
- `access_level` is permitted only in these admin controllers, never in params
  a member submits about themselves.

## Approaches

1. **Index plus edit page, memberships as a nested resource (chosen).**
   `/admin/budgets` lists budgets with a "New budget" card. Each budget's
   edit page holds the rename form, the members table and an "Add a person"
   form. Membership changes are `Admin::Budgets::MembershipsController`
   (`create`, `update`, `destroy`). It follows Manage users and the
   RESTful-only routes rule.
2. **Everything on one page**, with members edited inline in the index table.
   Too crowded once there are a few budgets, each with several members.
3. **A separate page per membership** (`memberships/:id/edit`). An extra page
   just to flip one setting.

The user approved approach 1 and asked for removing a person, but not
deleting a budget.

## Design

### Routes

```ruby
namespace :admin do
  resources :budgets, only: %i[index create edit update] do
    resources :memberships, only: %i[create update destroy], module: :budgets
  end
end
```

The "New budget" form is a card on the index page (like "Invite someone" on
Manage users), so there's no `new` action.

### Controllers (both inherit `Admin::BaseController`)

- `Admin::BudgetsController`
  - `index`: all budgets, `Budget.ordered_by_name`, with each budget's member
    count and admin count from one grouped query.
  - `create`: looks the user up with `User.find_by(id: params[:user_id])` and
    builds one membership with `access_level: :admin` only if that finds
    someone. With no user, the budget's own `has_a_member` check adds "A
    budget needs at least one member." On success, redirects to the budget's
    edit page with a success toast. On error, re-renders the index with 422.
  - `edit`, `update`: rename only (`params.permit(:name)`). The edit page's
    title and heading use `name_in_database`, so a failed blank rename doesn't
    render an empty heading.
- `Admin::Budgets::MembershipsController`
  - `create`: adds a user (`User.find_by(id: params[:user_id])`) with
    `normal` or `admin` (from a "Budget admin" checkbox). No such user: an
    `error:` toast. Already a member (including a double submit that hits the
    unique index, `ActiveRecord::RecordNotUnique`): a `warning:` toast,
    because nothing changed.
  - `update`: sets `access_level` to `normal` or `admin`.
  - `destroy`: removes the membership.
  - All redirect back to the budget's edit page with a toast: `success:` when
    the change happened, `warning:` when nothing changed, `error:` when it was
    refused.

### Keeping a budget admin

`BudgetMembership` gets a model-level guard: changing the access level away
from `admin`, or destroying the membership, fails when no other admin
membership exists for its budget. It doesn't apply when the whole budget is
destroyed or a user is removed (both set `destroyed_by_association`). Removing
a user still deletes their memberships, as it does today, even if that leaves
a budget with no admin. The "No admin" badge on the Manage budgets list shows
which budgets need an admin added.

The guard checks, then writes. Two app admins demoting a budget's two admins
at the same moment could both pass. That's accepted for a page only app
admins use.

Removing a person from a budget keeps the requests they made in it, with
`requested_by` still pointing at them. That's intended: the request's
requester is only checked on create or when the budget or requester changes.

### Views (RubyUI, `Components::Page`)

- `Views::Admin::Budgets::Index` (`width: :table`):
  - A "New budget" card with Name (`Input`), First member (`NativeSelect` of
    every user by `full_name`, which falls back to the email, with the current
    admin selected) and a Create button. The `FormFieldError` under First
    member shows the budget's base errors.
  - A table: Name (with a "No admin" `destructive`-variant badge when the
    budget has no admin), Members (count), and an Edit link.
  - An empty state when there are no budgets.
- `Views::Admin::Budgets::Edit` (`width: :table`):
  - A "Budget name" card with the rename form.
  - A members table: Name (or email if they have no name), Email, Role (an
    "Admin" brand badge or "Member"), and actions. The actions are "Make
    admin" or "Make member", and Remove behind an `AlertDialog`. The actions
    that would leave no admin are hidden for the last admin.
  - An "Add a person" card: `NativeSelect` of users who aren't members yet,
    a "Budget admin" `Checkbox`, and an Add button. When everyone is already a
    member, the card says so instead.
- Sidebar user menu: "Manage budgets" (Lucide `Wallet`) under Manage users,
  for app admins.

### Tests

- Model: the last-admin guard (demote and destroy refused; fine when another
  admin exists; destroying a budget or a user still works).
- Sidebar (`test/components/app_sidebar_test.rb`): admins see Manage budgets,
  members don't.
- Controllers: 404 for non-admins on every action; create (with membership),
  invalid name, unknown first member, rename, add, add an unknown user, add a
  duplicate, promote, demote, last-admin refusal, remove; the "No admin"
  badge after `users(:admin).destroy!` (both fixture budgets lose their only admin).
- System: create a budget, add a person, make them admin, remove them.
- `test/routing/routes_test.rb` already covers the new routes.

### Docs

- Root `CLAUDE.md` "Project state": the new pages and routes, the last-admin
  rule, and the sidebar menu sentence.
- `app/components/CLAUDE.md`: the sidebar menu now lists Manage budgets.
- `test/CLAUDE.md`, if fixtures change.
- Comments: the header of `app/components/app_sidebar.rb` (menu items) and
  the `BudgetMembership` class comment ("Only a budget admin may change
  access_level" becomes "only a budget admin or an app admin").

## Calls made on the user's behalf

- The first member defaults to the admin who creates the budget, and can be
  changed to anyone.
- Invited users (who haven't accepted yet) can be added to budgets. They see
  them once they accept.
- People are listed as "First Last", or their email when they have no name yet
  (`User#full_name` already does this).
- No `new` action: the create form is a card on the list, like "Invite
  someone" on Manage users.
- Adding someone who's already a member is a `warning:` toast (nothing
  changed), not an `error:`.

## Left to the builder

- Exact copy, test names and fixture names.
- How `last_admin?` is computed per row (a query per row is fine at this
  scale).
