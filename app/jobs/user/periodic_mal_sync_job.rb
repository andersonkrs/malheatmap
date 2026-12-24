class User::PeriodicMALSyncJob < ApplicationJob
  queue_as :within_20_hours

  limits_concurrency to: 1, key: ->(user) { user.id }, on_conflict: :discard, duration: 15.days

  retry_on MAL::Errors::ProfileNotFound, MAL::Errors::UnableToNavigateToHistoryPage, attempts: 15, wait: :polynomially_longer do |job, error|
    Yabeda.mal_sync.total.increment({ result: "failure" })
    user, = job.arguments

    # When a profile is not found we assume it is an account that has no linkage anymore
    # So we deactivate this profile to avoid keep crawling it with no purpose
    user.schedule_deactivation(reason: error.message)
  end

  retry_on MAL::Errors::CommunicationError, attempts: 11, wait: :polynomially_longer do |job, error|
    Yabeda.mal_sync.total.increment({ result: "failure" })
    Rails.logger.warn("Discarding #{job.class.name} after #{job.executions} attempts due to #{error.class}")
  end

  def perform(user)
    unless user.eligible_for_mal_sync?
      Rails.logger.info("User #{user.username} is not eligible for sync: #{user.mal_synced_at}")
      return
    end

    user.crawler_pipeline.execute!
    Yabeda.mal_sync.total.increment({ result: "success" })
  end
end
