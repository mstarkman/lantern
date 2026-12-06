Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "landing#index"

  # Sign-in and sign-out through WorkOS AuthKit (SessionsController). These
  # paths are registered on the Lantern application in WorkOS: changing one
  # means changing it there too.
  get "auth/login" => "sessions#new", as: :sign_in
  get "auth/callback" => "sessions#create", as: :auth_callback
  delete "auth/logout" => "sessions#destroy", as: :sign_out

  # Where users land after signing in.
  get "home" => "home#show", as: :home

  # The signed-in user's name and email (SettingsController).
  resource :settings, only: %i[show update]

  # Admins only (AdminController).
  get "admin" => "admin#show", as: :admin
  post "admin/workos_sync" => "admin#sync_workos", as: :admin_workos_sync
end
