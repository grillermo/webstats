Rails.application.routes.draw do
  devise_for :users, skip: [:registrations, :passwords]

  authenticate :user do
    mount Blazer::Engine, at: "/blazer"
  end

  get "/health", to: "health#show"
end
