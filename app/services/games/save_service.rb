module Games
  # ゲームの新規登録・更新に関する一連の業務処理を実行するユースケースサービス
  # （あらすじ翻訳 → DB保存 → 経験値・トロフィー・アクティビティ処理 → IGDB画像添付）
  class SaveService
    Result = Struct.new(
      :success,
      :game,
      :previous_level,
      :previous_exp,
      :new_level,
      :new_exp,
      :earned_exp_results,
      :newly_unlocked_trophies,
      keyword_init: true
    ) do
      def success?
        success
      end
    end

    def initialize(
      translator: External::DeeplTranslator.new,
      igdb_client: External::IgdbClient.new,
      reward_service: Games::ProgressRewardService.new
    )
      @translator = translator
      @igdb_client = igdb_client
      @reward_service = reward_service
    end

    # 新しいゲームを作成して保存する
    def create(user:, attributes:, igdb_image_url: nil, has_uploaded_image: false)
      game = user.games.build(attributes)
      game.description = @translator.translate_to_japanese_if_needed(game.description)

      save_with_rewards(
        user: user,
        game: game,
        igdb_image_url: igdb_image_url,
        has_uploaded_image: has_uploaded_image
      )
    end

    # 既存のゲーム情報を更新する
    def update(user:, game:, attributes:, igdb_image_url: nil, has_uploaded_image: false)
      game.assign_attributes(attributes)

      save_with_rewards(
        user: user,
        game: game,
        igdb_image_url: igdb_image_url,
        has_uploaded_image: has_uploaded_image
      )
    end

    private

    # ゲーム保存・報酬計算・IGDBカバー画像添付を順番に実行して結果を返す
    def save_with_rewards(user:, game:, igdb_image_url:, has_uploaded_image:)
      previous_level = user.level
      previous_exp = user.exp

      unless game.save
        return Result.new(
          success: false,
          game: game,
          previous_level: previous_level,
          previous_exp: previous_exp,
          new_level: user.level,
          new_exp: user.exp,
          earned_exp_results: [],
          newly_unlocked_trophies: []
        )
      end

      reward_result = @reward_service.call(game: game, used_timer: false)

      # ユーザーによる画像アップロードがない場合のみ、IGDBから選んだカバー画像を添付する
      if !has_uploaded_image && igdb_image_url.present?
        @igdb_client.attach_cover_image(game, igdb_image_url)
      end

      user.reload

      Result.new(
        success: true,
        game: game,
        previous_level: previous_level,
        previous_exp: previous_exp,
        new_level: user.level,
        new_exp: user.exp,
        earned_exp_results: reward_result.earned_exp_results,
        newly_unlocked_trophies: reward_result.newly_unlocked_trophies
      )
    end
  end
end
