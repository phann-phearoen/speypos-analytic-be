Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  post "auth/register", to: "auth#register"
  post "auth/login", to: "auth#login"
  get "auth/me", to: "auth#me"
  delete "auth/logout", to: "auth#logout"

  post "pos/handshake", to: "pos_handshakes#create"

  resources :stores, only: %i[create show update] do
    resources :store_clients, path: "clients", only: %i[index create show destroy] do
      post :rotate, on: :member
    end

    resources :event_batches, only: %i[index create show] do
      resources :events, only: %i[index create]
    end

    resources :ingredient_trackers, only: %i[index show create]
    resources :menu_item_projections, only: %i[index show create] do
      collection do
        get :suggestions
        post :accept_suggestions
      end
    end
    resources :menu_item_tracker_mappings, path: "menu_item_mappings", only: %i[index show create]
    resources :inventory_movements, only: %i[index show create]
    resources :ingredient_audit_sessions, only: %i[index create show update destroy]

    resource :notification_setting, only: %i[show update], controller: "store_notification_settings"

    resources :store_users, only: %i[index create], path: "users"
  end

  namespace :api do
    namespace :v1 do
      resources :stores, only: [] do
        namespace :reports do
          resources :weekly_sales_reports, only: %i[index show]
        end

        namespace :dashboard do
          resources :sales, only: :index
        end
      end
    end
  end
end
