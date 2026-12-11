# ユーザーが獲得したトロフィーの履歴モデル（UserとTrophyの中間テーブル）
class UserTrophy < ApplicationRecord
  belongs_to :user
  belongs_to :trophy

  validates :trophy_id, uniqueness: { scope: :user_id }
end
