Sentry.init do |config|
  config.dsn = ENV["SENTRY_DSN"]
  config.enabled_environments = %w[production]
  config.breadcrumbs_logger = [ :active_support_logger, :http_logger ]
  config.excluded_exceptions += [
    "MAL::Errors::CommunicationError",
    "MAL::Errors::ProfileNotFound",
    "MAL::Errors::UnableToNavigateToHistoryPage"
  ]
end
