require "test_helper"

class User::PeriodicMALSyncJobTest < ActiveJob::TestCase
  test "performs crawler pipeline when the user is eligible for sync" do
    fake_pipeline = mock(:pipeline)
    fake_pipeline.expects(:execute!).returns(nil)
    User.any_instance.stubs(:crawler_pipeline).returns(fake_pipeline)

    user = User.create!(username: "john-bass", mal_synced_at: 1.day.ago)

    assert_difference -> { Yabeda.mal_sync.total.get(result: "success").to_i }, 1 do
      User::PeriodicMALSyncJob.perform_now(user)
    end
  end

  test "does not execute pipeline when the user is not eligible" do
    fake_pipeline = mock(:pipeline)
    fake_pipeline.expects(:execute!).never
    User.any_instance.stubs(:crawler_pipeline).returns(fake_pipeline)

    user = User.create!(username: "john-bass", mal_synced_at: 1.hour.ago)

    User::PeriodicMALSyncJob.perform_now(user)
  end

  test "enqueues user deactivation when the retries are exhausted and the user is a legacy account" do
    user = User.create!(username: "john-bass", mal_synced_at: nil, mal_id: nil, mal_synced_at: nil)
    error_message = "Profile not found for username %{username}. Please check if you typed it correctly."
    error = MAL::Errors::ProfileNotFound.new(error_message)

    fake_pipeline = mock(:fake_pipeline)
    fake_pipeline.stubs(:execute!).raises(error)
    User.any_instance.stubs(:crawler_pipeline).returns(fake_pipeline)

    User::PeriodicMALSyncJob.perform_later(user)

    freeze_time

    16.times do
      perform_enqueued_jobs only: User::PeriodicMALSyncJob
    end

    assert_enqueued_with(
      job: User::Deactivatable::DeactivationJob,
      args: [
        user.id,
        user.updated_at,
        error_message
      ],
      at: User::Deactivatable::DEACTIVATION_BUFFER.from_now.noon
    )
  end

  test "counts every failed attempt as a failure and still retries" do
    user = User.create!(username: "john-bass", mal_synced_at: 1.day.ago)

    [
      MAL::Errors::CommunicationError.new("Code: 405"),
      MAL::Errors::ProfileNotFound.new("Profile not found"),
      MAL::Errors::UnableToNavigateToHistoryPage.new(body: "", uri: "")
    ].each do |error|
      fake_pipeline = mock(:fake_pipeline)
      fake_pipeline.stubs(:execute!).raises(error)
      User.any_instance.stubs(:crawler_pipeline).returns(fake_pipeline)

      assert_difference -> { Yabeda.mal_sync.total.get(result: "failure").to_i }, 1 do
        assert_no_difference -> { Yabeda.mal_sync.total.get(result: "success").to_i } do
          assert_enqueued_jobs 1, only: User::PeriodicMALSyncJob do
            User::PeriodicMALSyncJob.perform_now(user)
          end
        end
      end
    end
  end

  test "retries MAL communication errors with increasing waits and discards after the last attempt" do
    user = User.create!(username: "john-bass", mal_synced_at: 1.day.ago)

    fake_pipeline = mock(:fake_pipeline)
    fake_pipeline.stubs(:execute!).raises(MAL::Errors::CommunicationError.new("Code: 405"))
    User.any_instance.stubs(:crawler_pipeline).returns(fake_pipeline)

    freeze_time

    User::PeriodicMALSyncJob.perform_later(user)

    previous_wait = 0

    10.times do
      perform_enqueued_jobs only: User::PeriodicMALSyncJob

      wait = enqueued_jobs.last[:at] - Time.current.to_f

      assert_operator wait, :>, previous_wait
      previous_wait = wait
    end

    assert_difference -> { Yabeda.mal_sync.total.get(result: "failure").to_i }, 1 do
      assert_no_enqueued_jobs only: User::PeriodicMALSyncJob do
        perform_enqueued_jobs only: User::PeriodicMALSyncJob
      end
    end
  end
end
