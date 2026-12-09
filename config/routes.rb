Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]
  resources :passwords, param: :token, only: %i[new create edit update]
  resources :invitations, param: :token, only: %i[edit update]

  # Admin-only (Admin::BaseController returns 404 to everyone else). Manage users
  # at /admin/users; the invite form on that page posts to admin_invitations_path.
  # Manage budgets at /admin/budgets: its create form is on the index, and each
  # budget's edit page adds, changes and removes its members (memberships).
  namespace :admin do
    resources :users, only: %i[index edit update destroy]
    resources :budgets, only: %i[index create edit update] do
      resources :memberships, only: %i[create update destroy], module: :budgets
    end
    resources :invitations, only: :create do
      resource :resend, only: :create, module: :invitations
    end
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "landing#index"

  # The signed-in dashboard at /dashboard. Requires sign-in (DashboardsController inherits SignedInController).
  resource :dashboard, only: :show

  # A budget's own page, opened from its tile on the dashboard. Only the budget's
  # members can see it; everyone else gets a 404 (BudgetsController#show).
  resources :budgets, only: :show do
    resources :requests, only: %i[index new create edit update destroy], module: :budgets do
      # Mark a request complete (POST) or not complete (DELETE) from the list.
      resource :completion, only: %i[create destroy], module: :requests
    end
  end

  # Your own name (and, later, theme). Nameless users are sent here (SignedInController#require_name).
  resource :settings, only: %i[edit update]
end
