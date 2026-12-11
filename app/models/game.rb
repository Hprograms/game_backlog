# ユーザーが登録・管理するゲーム1本分のデータモデル
# 経験値付与やトロフィー解放などの業務フローは Games::SaveService / Games::TimerRecorder が担当する
class Game < ApplicationRecord
  # ゲームの進行ステータス定数
  STATUS_BACKLOG = "未着手".freeze
  STATUS_PLAYING = "プレイ中".freeze
  STATUS_CLEARED = "クリア済".freeze
  STATUSES = [ STATUS_BACKLOG, STATUS_PLAYING, STATUS_CLEARED ].freeze

  # 登録フォームで選択可能なプラットフォーム一覧
  PLATFORMS = [ "Switch", "PS5", "PS4", "Xbox", "PC", "その他" ].freeze

  # 登録フォームで選択可能なジャンル一覧
  GENRES = [ "RPG", "アクション", "アドベンチャー", "シミュレーション", "スポーツ", "その他" ].freeze

  MINUTES_PER_HOUR = 60

  belongs_to :user
  has_many :activities, dependent: :destroy
  has_one_attached :image

  before_validation :convert_play_time_parts_to_minutes, if: :play_time_parts_assigned?
  before_save :promote_backlog_to_playing_if_played
  before_create :mark_initial_progress_as_awarded

  validates :title, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :rating, numericality: { in: 1..5 }, allow_nil: true
  validate :play_time_cannot_be_decreased, on: :update

  # フォームの「時間」欄から受け取った値を整数（またはnil）で保持する
  def play_time_hours=(hours)
    if hours.present?
      @play_time_hours = hours.to_i
    else
      @play_time_hours = nil
    end
  end

  # 総プレイ時間（分）から「時間」部分を返す
  def play_time_hours
    if instance_variable_defined?(:@play_time_hours)
      return @play_time_hours
    end

    if play_time.nil?
      return nil
    end

    play_time / MINUTES_PER_HOUR
  end

  # フォームの「分」欄から受け取った値を整数（またはnil）で保持する
  def play_time_minutes=(minutes)
    if minutes.present?
      @play_time_minutes = minutes.to_i
    else
      @play_time_minutes = nil
    end
  end

  # 総プレイ時間（分）から「分」部分を返す
  def play_time_minutes
    if instance_variable_defined?(:@play_time_minutes)
      return @play_time_minutes
    end

    if play_time.nil?
      return nil
    end

    play_time % MINUTES_PER_HOUR
  end

  private

  # フォームから時間・分の仮想属性が渡されたかを判定する
  def play_time_parts_assigned?
    instance_variable_defined?(:@play_time_hours) || instance_variable_defined?(:@play_time_minutes)
  end

  # フォームの「時間」「分」を合計の分数（play_timeカラム）に変換してセットする
  def convert_play_time_parts_to_minutes
    if play_time_hours.blank? && play_time_minutes.blank?
      self.play_time = nil
      return
    end

    hours_value = play_time_hours.to_i
    minutes_value = play_time_minutes.to_i
    self.play_time = (hours_value * MINUTES_PER_HOUR) + minutes_value
  end

  # 「未着手」のゲームに1分以上プレイ時間が記録されたら自動的に「プレイ中」へ進める
  def promote_backlog_to_playing_if_played
    if status == STATUS_BACKLOG && play_time.to_i >= 1
      self.status = STATUS_PLAYING
    end
  end

  # 新規登録時にすでに記録されていたプレイ時間やクリア済状態は「過去の記録」として扱い、
  # 登録直後に経験値が重複付与されないように付与済みフラグ・時間を初期設定する
  def mark_initial_progress_as_awarded
    self.awarded_play_time = play_time || 0
    if status == STATUS_CLEARED
      self.exp_awarded_for_clear = true
    end
  end

  # プレイ時間を前回の記録より減らす操作を禁止する（経験値の整合性を保つため）
  def play_time_cannot_be_decreased
    if play_time.blank? || play_time_was.blank?
      return
    end

    if play_time < play_time_was
      errors.add(:base, "プレイ時間を現在の記録より減らすことはできません")
    end
  end
end
