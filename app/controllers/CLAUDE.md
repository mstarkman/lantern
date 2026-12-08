# Controllers and routes

## RESTful routes only: no vanity routes

Every route in `config/routes.rb` is a `resources` or `resource` with only the seven standard actions (`index`, `show`, `new`, `create`, `edit`, `update`, `destroy`). Never add:

- custom actions: `member { post :resend }`, `collection { get :search }`, `post :resend, on: :member`;
- hand-written paths: `get "home" => "home#show"`, `post "invitations/:id/resend" => ...`.

The only exceptions are `root` and the generated `/up` health check.

If you're sure an action can't be modelled as a resource (see below), don't add a custom route anyway. Ask the user first with AskUserQuestion, and only when it's absolutely necessary. Say which route you need and why no resource fits, and add it only if they agree.

When you need an action that isn't one of the seven, it's a new resource with its own controller. Name the thing the action creates, changes or shows, and nest it under the resource it belongs to:

```ruby
# Resending an invitation: POST /admin/invitations/:invitation_id/resend
namespace :admin do
  resources :invitations, only: %i[index create] do
    resource :resend, only: :create, module: :invitations
  end
end
```

That routes to `Admin::Invitations::ResendsController#create` in `app/controllers/admin/invitations/resends_controller.rb`, and the helper is `admin_invitation_resend_path(invitation)`. Its tests go in `test/controllers/admin/invitations/resends_controller_test.rb`.

For a page with one instance per user, such as a dashboard or settings, use a singular `resource` (`resource :dashboard, only: :show`, `resource :settings, only: %i[edit update]`), which routes to the plural controller (`DashboardsController`, `SettingsController`).

Limit each resource to the actions its controller has with `only:`. `test/routing/routes_test.rb` fails if any route points at an action its controller doesn't define.
