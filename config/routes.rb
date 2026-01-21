Rails.application.routes.draw do
  root "playlists#index"

  resources :playlists, only: [:index, :show, :new, :create, :edit, :update, :destroy] do
    member do
      patch :play
      post :sync
      post :enrich
      post :clear_cache
    end
    resources :videos, only: [:show], param: :position, controller: 'playlist/videos'
  end

  # Admin routes at top level - stable URLs, simpler paths
  resources :videos, only: [:edit, :update, :destroy] do
    member do
      get :stream
      patch :reprocess
    end
  end

  # Custom direct route for play
  direct :play do |video, options = {}|
    route_for :playlist_video, video.playlist, video.position, options
  end

  # Video stream with chyron overlay
  get "streams/:id", to: "streams#show", as: :stream
  get "streams/:id/status", to: "streams#status", as: :stream_status

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
end
