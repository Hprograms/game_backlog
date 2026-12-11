# ゲーム関連の画面表示に使うヘルパー
module GamesHelper
  MINUTES_PER_HOUR = 60

  # 分単位のプレイ時間を「○時間○分」または「○分」の読みやすい文字列に変換する
  def format_play_time(minutes)
    if minutes.nil?
      return "未記録"
    end

    hours, remaining_minutes = minutes.divmod(MINUTES_PER_HOUR)
    if hours.positive?
      "#{hours}時間#{remaining_minutes}分"
    else
      "#{remaining_minutes}分"
    end
  end
end
