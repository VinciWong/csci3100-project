Rails.application.routes.draw do
  devise_for :users

  root "items#index"

  resources :items, only: %i[index show new create edit update] do
    member do
      patch :confirm_collection
    end
    resources :claims, only: %i[new create]
  end

  resources :claims, only: %i[index show] do
    member do
      patch :approve
      patch :reject
    end
  end

  namespace :staff do
    get "dashboard", to: "dashboard#show", as: :dashboard
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
