Rails.application.routes.draw do
  devise_for :users, skip: [:registrations, :passwords]

  authenticate :user do
    mount Blazer::Engine, at: "/blazer"
  end

  get "/health", to: "health#show"

  namespace :api do
    namespace :v1 do
      get :openapi, to: "openapi#show", defaults: { format: :yaml }
      resources :visits, only: [:create]
      resources :events, only: [:create]
    end
  end
end
