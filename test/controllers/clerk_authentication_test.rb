require "test_helper"

class ClerkAuthenticationTest < ActiveSupport::TestCase
  test "Clerkセッションがない場合は未認証と判定する" do
    controller = ApplicationController.new
    proxy = Struct.new(:user?).new(false)

    controller.stub(:clerk, proxy) do
      assert_not controller.clerk_authenticated?
      assert_nil controller.current_clerk_user
      assert_nil controller.current_user
    end
  end

  test "Clerkセッションがある場合はSDKユーザーからアプリユーザーを解決する" do
    controller = ApplicationController.new
    clerk_user = build_clerk_user("user_clerk_session", "session@example.com")
    proxy = Struct.new(:user?, :user).new(true, clerk_user)

    controller.stub(:clerk, proxy) do
      assert controller.clerk_authenticated?
      assert_equal clerk_user, controller.current_clerk_user
      assert_equal "user_clerk_session", controller.current_user.clerk_user_id
    end
  end
end
