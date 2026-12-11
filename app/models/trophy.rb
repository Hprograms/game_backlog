# 獲得可能なトロフィーのマスターデータモデル
class Trophy < ApplicationRecord
  DEFAULT_IMAGE_PATH = "trophies/trophy.png".freeze

  # トロフィー一覧のカテゴリ定義（表示順・見出し・画像フォルダ・対象コード接頭辞）
  CATEGORIES = [
    { id: "level", title: "レベル到達", folder: "levels", prefixes: [ "level_" ] },
    { id: "clear", title: "ゲームクリア数", folder: "clears", prefixes: [ "clear_" ] },
    { id: "play-time", title: "プレイ時間", folder: "times", prefixes: [ "play_time_", "total_play_time_" ] },
    { id: "genre", title: "ジャンルマスター", folder: "genre", prefixes: [ "genre_" ] }
  ].freeze

  has_many :user_trophies, dependent: :destroy
  has_many :users, through: :user_trophies

  validates :code, presence: true, uniqueness: true

  # トロフィーコードに対応する画像アセットのパスを返す（該当カテゴリがなければデフォルト画像を返す）
  def self.image_path_for_code(code)
    code_string = code.to_s
    category = CATEGORIES.find do |entry|
      entry[:prefixes].any? { |prefix| code_string.start_with?(prefix) }
    end

    if category.present?
      "trophies/#{category[:folder]}/#{code_string}.png"
    else
      DEFAULT_IMAGE_PATH
    end
  end

  # このトロフィーに対応する画像アセットのパスを返す
  def image_path
    self.class.image_path_for_code(code)
  end

  # トロフィー一覧をカテゴリ別にグループ化した配列を返す
  def self.grouped_by_category(trophies)
    CATEGORIES.map do |category|
      matched_trophies = trophies.select do |trophy|
        trophy_code = trophy.code.to_s
        category[:prefixes].any? { |prefix| trophy_code.start_with?(prefix) }
      end

      category.merge(trophies: matched_trophies)
    end
  end
end
