# 冒険の書（ユーザーのプレイ開始・クリア・レビュー・レベルアップ・トロフィー獲得履歴）のモデル
class Activity < ApplicationRecord
  ACTION_STARTED = "started".freeze
  ACTION_CLEARED = "cleared".freeze
  ACTION_REVIEWED = "reviewed".freeze
  ACTION_LEVEL_UP = "level_up".freeze
  ACTION_TROPHY_UNLOCKED = "trophy_unlocked".freeze

  ACTION_TYPES = [
    ACTION_STARTED,
    ACTION_CLEARED,
    ACTION_REVIEWED,
    ACTION_LEVEL_UP,
    ACTION_TROPHY_UNLOCKED
  ].freeze

  belongs_to :user
  belongs_to :game

  validates :action_type, inclusion: { in: ACTION_TYPES }
  validates :occurred_at, presence: true
end
