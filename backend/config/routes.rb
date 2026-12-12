Rails.application.routes.draw do
  # ロードバランサー・CloudFront等からのヘルスチェック用エンドポイント
  get "up" => "rails/health#show", as: :rails_health_check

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
end
