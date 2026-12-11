# 全画面で共通して使うビュー用ヘルパー
module ApplicationHelper
  # Userオブジェクトから現在レベル内の経験値進捗情報を計算して返す
  def level_progress(user)
    level_progress_for(level: user.level, exp: user.exp)
  end

  # レベルと累計経験値から現在レベル内の経験値進捗情報を計算して返す
  def level_progress_for(level:, exp:)
    Gamification::LevelCalculator.new.progress(level: level, exp: exp)
  end

  # ClerkJSを読み込むためのフロントエンドAPI URLを公開鍵から復号して返す
  def clerk_frontend_api_url
    publishable_key = Clerk.configuration.publishable_key
    unless publishable_key.present? && Clerk::Utils.valid_publishable_key?(publishable_key)
      raise Clerk::ConfigurationError, "A valid CLERK_PUBLISHABLE_KEY is required to load ClerkJS"
    end

    frontend_api = Clerk::Utils.decode_publishable_key(publishable_key).delete_suffix("$")
    "https://#{frontend_api}"
  end
end
