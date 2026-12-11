# ReactフロントエンドからRails JSON APIへアクセスするためのCORS設定
Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    allowed_origins = ENV.fetch(
      "FRONTEND_ORIGINS",
      "http://localhost:5173,http://127.0.0.1:5173"
    ).split(",").map(&:strip)

    origins(*allowed_origins)

    resource "/api/*",
      headers: :any,
      methods: [ :get, :post, :put, :patch, :delete, :options, :head ],
      credentials: true

    resource "/rails/active_storage/*",
      headers: :any,
      methods: [ :get, :options, :head ]
  end
end
