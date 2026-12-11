Rails.application.routes.draw do
  # Reactフロントエンド向けのJSON API（/api/v1/...）
  namespace :api do
    namespace :v1 do
      resource :me, only: [ :show ], controller: "me"
      resource :profile, only: [ :update ]

      resources :games, only: [ :index, :show, :create, :update, :destroy ] do
        collection do
          get :search
        end
        member do
          post :timer_update
        end
      end

      resources :trophies, only: [ :index ]
      resources :activities, only: [ :index ]
    end
  end

  # 既存のRailsビュー用ルート（移行期間中の互換性維持）
  resources :games do
    collection do
      get :search
    end
    member do
      post :timer_update
    end
  end
  resources :trophies, only: [ :index ]
  resources :activities, only: [ :index ]
  resource :profile, only: [ :edit, :update ]
  root to: "home#index"
end
