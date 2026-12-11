require "test_helper"

# GamesControllerの基本CRUD・一覧集計・IGDB検索・アクセス制御を検証するテスト
class GamesControllerTest < ActionDispatch::IntegrationTest
  self.fixture_table_names = []

  def setup
    @clerk_user = build_clerk_user("user_clerk_games_test", "test@example.com")
    @user = User.create!(
      email: "test@example.com",
      clerk_user_id: @clerk_user.id,
      name: "テスト勇者"
    )
    @game = Game.create!(
      title: "ゼルダの伝説",
      platform: "Switch",
      genre: "アクション",
      status: Game::STATUS_BACKLOG,
      user: @user
    )
  end

  test "ログインなしで一覧画面にアクセスするとリダイレクトされる" do
    get games_path
    assert_redirected_to root_path
  end

  test "ユーザー名が未設定の場合は名前設定画面へ誘導される" do
    @user.update!(name: nil)

    with_clerk_session do
      get games_path
    end

    assert_redirected_to edit_profile_path
  end

  test "ログイン済みで一覧画面にアクセスでき、ヘッダーにレベルとEXP進捗を表示する" do
    with_clerk_session do
      get games_path
    end

    assert_response :success
    assert_select ".header-level-container"
    assert_select "span.text-white.fw-bold", text: "Lv.1"
    assert_select ".header-progress-track"
    assert_select ".header-level-container[title='0 / 100 EXP']"
  end

  test "一覧画面に現在のレベル内EXPと進捗バーを表示する" do
    @user.update!(level: 2, exp: 151)

    with_clerk_session do
      get games_path
    end

    assert_response :success
    assert_select "span.text-white.fw-bold", text: "Lv.2"
    assert_select ".header-level-container[title='51 / 130 EXP']"
    assert_select '.header-progress-fill[style="width: 39%"]'
  end

  test "一覧画面にタイマーUIとPLAYボタンを表示する" do
    with_clerk_session do
      get games_path
    end

    assert_response :success
    assert_select "html[data-controller='timer']"
    assert_select "#floating-timer[data-timer-target='floating'][hidden]"
    assert_select ".timer-warning[data-timer-target='warning'][hidden]"
    assert_select ".timer-modal-overlay[data-timer-target='overlay'][hidden]"
    assert_select ".timer-modal-poster[data-timer-target='poster'][hidden]"
    assert_select ".timer-modal-title[data-timer-target='modalTitle']"
    assert_select ".timer-modal-time-display[data-timer-target='modalTime']"
    assert_select "#timer-clear-check[data-timer-target='clearCheck'][data-action='change->timer#toggleClearWarning']"
    assert_select '[data-timer-target="clearWarning"][hidden]'
    assert_select "img.cracker-icon[src*='cracker']"
    assert_select "button[data-timer-target='saveButton'][data-action='click->timer#save']", text: "EXPを獲得して終了"
    assert_select "button[data-action='click->timer#resume']", text: /計測を再開する/
    assert_select "button.btn-play[data-action='click->timer#start'][data-game-id='#{@game.id}'][data-game-title='#{@game.title}']"
  end

  test "新規フォームにIGDBサジェスト用の項目が表示される" do
    with_clerk_session do
      get new_game_path
    end

    assert_response :success
    assert_select 'form[data-controller="game-form"]'
    assert_select '[data-game-form-target="suggestions"]'
    assert_select 'input[name="game[igdb_rating]"]'
    assert_select 'input[name="game[developer]"]'
    assert_select 'input[name="game[description]"]'
    assert_select 'input[name="game[play_time_hours]"]'
    assert_select 'input[name="game[play_time_minutes]"]'
    assert_select ".input-unit", text: "時間"
    assert_select ".input-unit", text: "分"
  end

  test "詳細画面に外部情報とプレイ記録が表示される" do
    @game.update!(
      developer: "開発スタジオ",
      description: "あらすじの1行目\nあらすじの2行目",
      igdb_rating: 91,
      rating: 4,
      purchased_at: Date.new(2026, 1, 2),
      started_at: Date.new(2026, 2, 3),
      finished_at: Date.new(2026, 3, 4),
      memo: "記録の1行目\n記録の2行目"
    )
    @game.update_columns(status: Game::STATUS_CLEARED, play_time: 130)

    with_clerk_session do
      get game_path(@game)
    end

    assert_response :success
    assert_select ".game-show-panel"
    assert_select ".game-show-placeholder"
    assert_select ".game-show-title", text: "ゼルダの伝説"
    assert_select ".game-show-developer", text: "開発スタジオ"
    assert_select ".game-show-tag--score", text: /91/
    assert_select ".game-description br"
    assert_select ".game-record-status.is-cleared", text: "クリア済"
    assert_select ".game-total-play-time", text: "2時間10分"
    assert_select ".game-rating .is-active", count: 4
    assert_select ".game-memo br"
    assert_select ".game-show-actions a[href='#{games_path}']"
    assert_select ".game-show-actions a[href='#{edit_game_path(@game)}']"
  end

  test "自分のゲームだけ表示される" do
    other_user = User.create!(email: "other@example.com")
    Game.create!(title: "他人のゲーム", platform: "PS5", genre: "RPG", status: Game::STATUS_BACKLOG, user: other_user)

    with_clerk_session do
      get games_path
    end

    assert_response :success
    assert_equal 1, assigns(:games).count
  end

  test "ログイン済みでゲームを登録できる" do
    assert_difference("Game.count", 1) do
      with_clerk_session do
        post games_path, params: {
          game: {
            title: "モンスターハンター",
            platform: "Switch",
            genre: "アクション",
            status: Game::STATUS_BACKLOG,
            play_time_hours: "2",
            play_time_minutes: "10"
          }
        }
      end
    end

    created_game = Game.order(:id).last
    assert_redirected_to game_path(created_game)
    assert_equal 130, created_game.play_time
  end

  test "IGDBの開発元とあらすじをゲームに保存できる" do
    with_clerk_session do
      post games_path, params: {
        game: {
          title: "メタデータ付きゲーム",
          status: Game::STATUS_BACKLOG,
          igdb_rating: 93,
          developer: "開発スタジオ",
          description: "ゲームのあらすじ"
        }
      }
    end

    created_game = Game.order(:id).last
    assert_redirected_to game_path(created_game)
    assert_equal 93, created_game.igdb_rating
    assert_equal "開発スタジオ", created_game.developer
    assert_equal "ゲームのあらすじ", created_game.description
  end

  test "ゲーム登録時に英語のあらすじを翻訳して保存する" do
    translated_texts = []
    fake_translator = Object.new
    fake_translator.define_singleton_method(:translate_to_japanese_if_needed) do |text|
      translated_texts << text
      "日本語のあらすじ。"
    end

    with_clerk_session do
      External::DeeplTranslator.stub(:new, fake_translator) do
        post games_path, params: {
          game: {
            title: "英語概要のゲーム",
            status: Game::STATUS_BACKLOG,
            description: "An English summary."
          }
        }
      end
    end

    created_game = Game.order(:id).last
    assert_redirected_to game_path(created_game)
    assert_equal "日本語のあらすじ。", created_game.description
    assert_equal [ "An English summary." ], translated_texts
  end

  test "IGDB検索結果をJSON形式で返す" do
    result = [ {
      name: "検索ゲーム",
      image: "https://images.igdb.com/image.jpg",
      igdb_rating: 93,
      developer: "開発スタジオ",
      description: "ゲームのあらすじ",
      platforms: [ "Switch" ],
      genres: [ "RPG" ]
    } ]
    fake_client = Object.new
    fake_client.define_singleton_method(:search) { |_query| result }

    with_clerk_session do
      External::IgdbClient.stub(:new, fake_client) do
        get search_games_path, params: { query: "検索ゲーム" }
      end
    end

    assert_response :success
    assert_equal result.as_json, response.parsed_body
  end

  test "タイトルなしでは登録できない" do
    assert_no_difference("Game.count") do
      with_clerk_session do
        post games_path, params: {
          game: { title: "", platform: "Switch", status: Game::STATUS_BACKLOG }
        }
      end
    end

    assert_response :unprocessable_entity
  end

  test "ログインなしでは登録できない" do
    assert_no_difference("Game.count") do
      post games_path, params: {
        game: { title: "モンスターハンター", status: Game::STATUS_BACKLOG }
      }
    end

    assert_redirected_to root_path
  end

  test "自分のゲームを更新・削除でき、他人のゲームは操作できない" do
    other_user = User.create!(email: "other@example.com")
    other_game = Game.create!(title: "他人のゲーム", status: Game::STATUS_BACKLOG, user: other_user)

    with_clerk_session do
      patch game_path(@game), params: { game: { title: "更新後のタイトル", status: Game::STATUS_PLAYING } }
    end
    assert_redirected_to game_path(@game)
    assert_equal "更新後のタイトル", @game.reload.title

    with_clerk_session do
      patch game_path(other_game), params: { game: { title: "書き換え" } }
    end
    assert_redirected_to games_path
    assert_not_equal "書き換え", other_game.reload.title

    assert_no_difference("Game.count") do
      with_clerk_session do
        delete game_path(other_game)
      end
    end

    assert_difference("Game.count", -1) do
      with_clerk_session do
        delete game_path(@game)
      end
    end
    assert_redirected_to games_path
  end

  test "積みゲー総数・クリア率計算とステータス絞り込みが正しく動作する" do
    Game.create!(title: "クリア済みゲーム", status: Game::STATUS_CLEARED, user: @user)
    Game.create!(title: "プレイ中ゲーム", status: Game::STATUS_PLAYING, user: @user)

    with_clerk_session do
      get games_path
    end
    assert_response :success
    assert_equal 3, assigns(:total_count)
    assert_equal 33, assigns(:clear_rate)

    with_clerk_session do
      get games_path, params: { status: Game::STATUS_PLAYING }
    end
    assert_response :success
    assert_equal 1, assigns(:games).count
    assert_equal Game::STATUS_PLAYING, assigns(:games).first.status
  end
end
