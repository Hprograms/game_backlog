require "test_helper"

class TrophyTest < ActiveSupport::TestCase
  self.fixture_table_names = []

  test "トロフィーコードから対応する画像パスを解決できる" do
    assert_equal "trophies/levels/level_10.png", Trophy.image_path_for_code("level_10")
    assert_equal "trophies/clears/clear_1.png", Trophy.image_path_for_code("clear_1")
    assert_equal "trophies/times/play_time_100.png", Trophy.image_path_for_code("play_time_100")
    assert_equal "trophies/times/total_play_time_500.png", Trophy.image_path_for_code("total_play_time_500")
    assert_equal "trophies/genre/genre_rpg_5.png", Trophy.image_path_for_code("genre_rpg_5")
    assert_equal "trophies/trophy.png", Trophy.image_path_for_code("unknown_code")
  end

  test "トロフィー一覧をカテゴリ別にグループ化できる" do
    level_trophy = Trophy.create!(code: "level_10", name: "レベル10")
    clear_trophy = Trophy.create!(code: "clear_1", name: "初クリア")

    grouped = Trophy.grouped_by_category([ level_trophy, clear_trophy ])
    level_group = grouped.find { |category| category[:id] == "level" }
    clear_group = grouped.find { |category| category[:id] == "clear" }

    assert_equal [ level_trophy ], level_group[:trophies]
    assert_equal [ clear_trophy ], clear_group[:trophies]
  end
end
