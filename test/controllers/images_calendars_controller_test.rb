require "test_helper"

class Images::CalendarsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @user = users(:babyoda)
  end

  test "returns not found instead of raising when no image was generated yet" do
    assert_not @user.calendar_image.attached?
    assert_not @user.signature.attached?

    assert_enqueued_with(job: User::CalendarImages::GenerateJob) do
      get images_calendar_path(username: @user.username)
    end

    assert_response :not_found
  end

  test "redirects to the calendar image when attached" do
    @user.calendar_image.attach(
      io: StringIO.new("png"), filename: "calendar.png", content_type: "image/png"
    )

    get images_calendar_path(username: @user.username)

    assert_response :redirect
  end
end
