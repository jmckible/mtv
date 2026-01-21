Rails.application.routes.draw do
  root "playlists#index"

  resources :playlists, only: [:index, :show, :new, :create, :destroy] do
    member do
      get :play
      post :sync
      post :enrich
      post :clear_cache
    end
    resources :videos, only: [:edit, :update] do
      member do
        get :stream
      end
    end
  end

  namespace :admin do
    resources :playlists, only: [:index, :show, :edit, :update, :destroy] do
      member do
        post :sync
      end
      resources :videos, only: [:edit, :update, :destroy]
    end
  end

  # Video stream with chyron overlay
  get "streams/:id", to: "streams#show", as: :stream
  get "streams/:id/status", to: "streams#status", as: :stream_status

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
end
