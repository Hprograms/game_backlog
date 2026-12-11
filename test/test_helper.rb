ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "support/clerk_test_helper"

module ActiveSupport
  class TestCase
    # Windows環境ではPostgreSQLのスレッド並列実行でコネクション競合が起きるため、
    # Windows以外でのみ並列実行を有効化する
    unless Gem.win_platform?
      parallelize(workers: :number_of_processors, with: :threads)
    end

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    include ClerkTestHelper
  end
end
