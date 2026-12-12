ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "support/clerk_test_helper"

module ActiveSupport
  class TestCase
    # PostgreSQL（pg/libpq）はスレッド並列の transactional fixtures と競合し
    # Linux CI 環境でクラッシュ（double free）するため、OS を問わずシングルスレッドで実行する

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    include ClerkTestHelper
  end
end
