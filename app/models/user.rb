# アプリを利用するユーザーのデータモデル
# 経験値計算・トロフィー解放・Clerk同期の詳細ロジックは各Serviceクラスへ委譲する
class User < ApplicationRecord
  class ClerkIdentityConflict < StandardError; end

  MAX_NAME_LENGTH = 15

  has_many :games, dependent: :destroy
  has_many :activities, dependent: :destroy
  has_many :user_trophies, dependent: :destroy
  has_many :trophies, through: :user_trophies

  validates :name, length: { maximum: MAX_NAME_LENGTH }, allow_blank: true

  # 次のレベルに上がるために必要な経験値を返す
  def exp_required_for_next_level
    Gamification::LevelCalculator.new.exp_required_for_next_level(level)
  end

  # 指定したレベルに到達するまでの累計必要経験値を返す
  def total_exp_required_for_level(target_level)
    Gamification::LevelCalculator.new.total_exp_required_for_level(target_level)
  end

  # 経験値を加算してレベルを更新し、新しく獲得したトロフィーを返す
  def add_exp!(amount, game = nil)
    Gamification::ExperienceAwarder.new.call(
      user: self,
      amount: amount,
      trigger_game: game
    )
  end

  # 条件を満たした未獲得トロフィーをすべて解放し、新しく獲得したトロフィーを返す
  def unlock_trophies!(game = nil)
    Gamification::TrophyUnlocker.new.call(
      user: self,
      trigger_game: game
    )
  end

  # Clerkの認証ユーザー情報に対応するアプリ内Userを取得または作成する
  def self.find_or_create_for_clerk!(clerk_user)
    Users::ClerkSynchronizer.new.call(clerk_user)
  end
end
