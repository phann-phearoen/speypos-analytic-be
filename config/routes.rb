Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  post "auth/register", to: "auth#register"
  post "auth/login", to: "auth#login"
  get "auth/me", to: "auth#me"
  delete "auth/logout", to: "auth#logout"

  resources :stores, only: %i[create show] do
    resources :store_clients, path: "clients", only: %i[index create show] do
      post :rotate, on: :member
    end

    resources :event_batches, only: %i[index create show] do
      resources :events, only: %i[index create]
    end

    resources :store_users, only: :create, path: "users"
  end
end
