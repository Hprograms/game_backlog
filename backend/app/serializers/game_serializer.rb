# Gameモデルをフロントエンド向けJSONハッシュへ整形するシリアライザー
class GameSerializer
  include Rails.application.routes.url_helpers

  # ゲーム1件分の情報をJSON形式に変換する
  def serialize(game)
    {
      id: game.id,
      title: game.title,
      platform: game.platform,
      genre: game.genre,
      status: game.status,
      rating: game.rating,
      memo: game.memo,
      purchased_at: format_date(game.purchased_at),
      started_at: format_date(game.started_at),
      finished_at: format_date(game.finished_at),
      play_time: game.play_time,
      play_time_hours: game.play_time_hours,
      play_time_minutes: game.play_time_minutes,
      developer: game.developer,
      description: game.description,
      igdb_rating: game.igdb_rating,
      image_url: build_image_url(game),
      created_at: game.created_at.iso8601,
      updated_at: game.updated_at.iso8601
    }
  end

  private

  # 日付カラムをISO形式（YYYY-MM-DD）の文字列へ変換する
  def format_date(date)
    if date.nil?
      return nil
    end

    date.iso8601
  end

  # パッケージ画像が添付されていればActive Storageのパスを返す
  def build_image_url(game)
    unless game.image.attached?
      return nil
    end

    rails_blob_path(game.image, only_path: true)
  end
end
