require "test_helper"

module Api
  module V1
    # /api/v1/games のCRUD・検索・タイマー記録JSON APIを検証するテスト
    class GamesApiTest < ActionDispatch::IntegrationTest
      self.fixture_table_names = []

      setup do
        @clerk_user = build_clerk_user("user_clerk_api_games", "api-games@example.com")
        @user = User.create!(
          email: "api-games@example.com",
          clerk_user_id: @clerk_user.id,
          name: "API勇者"
        )
        @game = Game.create!(
          user: @user,
          title: "ゼルダの伝説",
          platform: "Switch",
          genre: "アクション",
          status: Game::STATUS_BACKLOG
        )
        Trophy.create!(code: "clear_1", name: "初クリア", description: "初めてクリアした証")
        Trophy.create!(code: "level_10", name: "レベル10", description: "レベル10に到達した証")
      end

      test "未認証のAPIリクエストは401 JSONを返す" do
        get api_v1_games_path, as: :json

        assert_response :unauthorized
        assert_equal "ログインしてください。", response.parsed_body["error"]
      end

      test "ゲーム一覧とステータス統計をJSONで取得できる" do
        Game.create!(user: @user, title: "クリア済みゲーム", status: Game::STATUS_CLEARED)

        with_clerk_session do
          get api_v1_games_path, as: :json
        end

        assert_response :success
        body = response.parsed_body
        assert_equal 2, body["games"].size
        assert_equal 2, body["stats"]["total_count"]
        assert_equal 1, body["stats"]["unplayed_count"]
        assert_equal 1, body["stats"]["cleared_count"]
        assert_equal 50, body["stats"]["clear_rate"]
      end

      test "ゲームを作成・更新してEXPリザルトと獲得トロフィーをJSONで受け取れる" do
        with_clerk_session do
          post api_v1_games_path, params: {
            game: { title: "新規RPG", platform: "PS5", genre: "RPG", status: Game::STATUS_BACKLOG }
          }, as: :json
        end

        assert_response :created
        created_id = response.parsed_body["game"]["id"]
        assert_nil response.parsed_body["exp_result"]

        with_clerk_session do
          patch api_v1_game_path(created_id), params: {
            game: { status: Game::STATUS_CLEARED }
          }, as: :json
        end

        assert_response :success
        body = response.parsed_body
        assert_equal 5_000, body["user"]["exp"]
        assert_equal 16, body["user"]["level"]
        assert_equal 5_000, body["exp_result"]["results"].first["exp"]
        assert_equal %w[clear_1 level_10], body["unlocked_trophies"].map { |trophy| trophy["code"] }.sort
      end

      test "タイマー記録APIでプレイ時間とボーナスEXPを反映し最新統計を返す" do
        with_clerk_session do
          post timer_update_api_v1_game_path(@game), params: {
            play_time_minutes: 10,
            status: "cleared"
          }, as: :json
        end

        assert_response :success
        body = response.parsed_body
        assert_equal 10, body["game"]["play_time"]
        assert_equal Game::STATUS_CLEARED, body["game"]["status"]
        assert_equal 5_024, body["user"]["exp"]
        assert_equal 100, body["stats"]["clear_rate"]
        assert_not_nil body["exp_result"]
        assert_equal %w[clear_1 level_10], body["unlocked_trophies"].map { |trophy| trophy["code"] }.sort
      end

      test "IGDB検索APIが結果をJSONで返す" do
        fake_client = Object.new
        fake_client.define_singleton_method(:search) { |_query| [ { name: "Dragon Quest" } ] }

        with_clerk_session do
          External::IgdbClient.stub(:new, fake_client) do
            get search_api_v1_games_path, params: { query: "Dragon" }, as: :json
          end
        end

        assert_response :success
        assert_equal "Dragon Quest", response.parsed_body["results"].first["name"]
      end

      test "ゲーム削除APIで自分のゲームを削除できる" do
        assert_difference("Game.count", -1) do
          with_clerk_session do
            delete api_v1_game_path(@game), as: :json
          end
        end

        assert_response :no_content
      end

      test "10本目のクリア済みゲーム登録時にclear_10トロフィーを返す" do
        Trophy.create!(code: "clear_10", name: "十番勝負", description: "ゲームを10本クリアした")
        8.times do |index|
          @user.games.create!(title: "Cleared game #{index}", status: Game::STATUS_BACKLOG)
        end
        @user.games.update_all(status: Game::STATUS_CLEARED)
        @user.unlock_trophies!

        with_clerk_session do
          post api_v1_games_path, params: {
            game: { title: "Tenth cleared game", status: Game::STATUS_CLEARED }
          }, as: :json
        end

        assert_response :created
        unlocked_codes = response.parsed_body["unlocked_trophies"].map { |trophy| trophy["code"] }
        assert_equal [ "clear_10" ], unlocked_codes
      end

      test "クリア済みゲームのジャンル変更で5本目のRPGトロフィーを返す" do
        Trophy.create!(code: "genre_rpg_5", name: "ロールプレイヤー", description: "RPGを5本クリアした証")
        4.times do |index|
          @user.games.create!(title: "RPG #{index}", genre: "RPG", status: Game::STATUS_BACKLOG)
        end
        @user.games.where(genre: "RPG").update_all(status: Game::STATUS_CLEARED)
        @game.update_columns(status: Game::STATUS_CLEARED)
        @user.unlock_trophies!(@game)

        with_clerk_session do
          patch api_v1_game_path(@game), params: { game: { genre: "RPG" } }, as: :json
        end

        assert_response :success
        unlocked_codes = response.parsed_body["unlocked_trophies"].map { |trophy| trophy["code"] }
        assert_equal [ "genre_rpg_5" ], unlocked_codes
      end

      test "IGDB画像添付の追加保存後も新規RPGトロフィー配列を維持する" do
        Trophy.create!(code: "genre_rpg_5", name: "ロールプレイヤー", description: "RPGを5本クリアした証")
        4.times do |index|
          @user.games.create!(title: "RPG #{index}", genre: "RPG", status: Game::STATUS_BACKLOG)
        end
        @user.games.where(genre: "RPG").update_all(status: Game::STATUS_CLEARED)
        @user.unlock_trophies!(@game)

        fake_client = Object.new
        fake_client.define_singleton_method(:attach_cover_image) { |game, _url| game.save! }

        External::IgdbClient.stub(:new, fake_client) do
          with_clerk_session do
            post api_v1_games_path, params: {
              game: { title: "Final Fantasy X", genre: "RPG", status: Game::STATUS_CLEARED },
              igdb_image_url: "https://images.igdb.com/cover.jpg"
            }, as: :json
          end
        end

        assert_response :created
        unlocked_codes = response.parsed_body["unlocked_trophies"].map { |trophy| trophy["code"] }
        assert_equal [ "genre_rpg_5" ], unlocked_codes
      end

      test "タイマー記録APIで0分・1分（最低1EXP）・不正値を正しく処理する" do
        with_clerk_session do
          post timer_update_api_v1_game_path(@game), params: { play_time_minutes: 0 }, as: :json
        end
        assert_response :success
        assert_equal 0, response.parsed_body["exp_result"]["new_exp"]
        assert_equal [], response.parsed_body["exp_result"]["results"]

        with_clerk_session do
          post timer_update_api_v1_game_path(@game), params: { play_time_minutes: 1 }, as: :json
        end
        assert_response :success
        assert_equal Game::STATUS_PLAYING, @game.reload.status
        assert_equal 3, @user.reload.exp

        with_clerk_session do
          post timer_update_api_v1_game_path(@game), params: { play_time_minutes: -1 }, as: :json
        end
        assert_response :unprocessable_entity

        with_clerk_session do
          post timer_update_api_v1_game_path(@game), params: { play_time_minutes: "invalid" }, as: :json
        end
        assert_response :unprocessable_entity
      end
    end
  end
end
