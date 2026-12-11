# 全コントローラーの基底クラス
# 認証処理は ClerkAuthentication Concern へ分離し、ここでは共通の画面表示データ準備を行う
class ApplicationController < ActionController::Base
  allow_browser versions: :modern

  include ClerkAuthentication

  before_action :load_pending_reward_modals

  private

  # リダイレクト後に1回だけ表示する「経験値リザルト」「トロフィー獲得」のセッションデータを取り出す
  # Viewの中でsession.deleteやDB検索を行わないようにするため、コントローラー側で安全に準備する
  def load_pending_reward_modals
    unless request.get? && request.format.html?
      return
    end

    if session[:exp_result_data].present?
      raw_exp_data = session.delete(:exp_result_data)
      @exp_result_data = raw_exp_data.deep_symbolize_keys
      @exp_result_game = find_exp_result_game(@exp_result_data)
    end

    if session[:unlocked_trophies_data].present?
      raw_trophies_data = session.delete(:unlocked_trophies_data)
      @unlocked_trophies_data = raw_trophies_data.map(&:deep_symbolize_keys)
    end
  end

  # 経験値リザルトモーダルに表示するパッケージ画像用のGameレコードを取得する
  def find_exp_result_game(exp_data)
    if current_user.nil?
      return nil
    end

    if exp_data[:game_id].present?
      return current_user.games.with_attached_image.find_by(id: exp_data[:game_id])
    end

    if exp_data[:game_title].present?
      return current_user.games.with_attached_image.find_by(title: exp_data[:game_title])
    end

    nil
  end
end
