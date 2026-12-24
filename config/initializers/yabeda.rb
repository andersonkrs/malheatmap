metrics_dir = Rails.root.join("storage/prometheus")
FileUtils.mkdir_p(metrics_dir)

Dir[metrics_dir.join("*.bin")].each do |file|
  pid = File.basename(file, ".bin")[/(\d+)\z/, 1]&.to_i
  next if pid.nil? || pid == Process.pid

  begin
    Process.kill(0, pid)
  rescue Errno::ESRCH
    File.delete(file)
  rescue Errno::EPERM
    next
  end
end

Prometheus::Client.config.data_store = Prometheus::Client::DataStores::DirectFileStore.new(dir: metrics_dir.to_s)

Yabeda.configure do
  group :mal_sync do
    counter :total, comment: "MAL user syncs by final result", tags: [:result]
  end
end

Rails.application.config.after_initialize do
  %w[success failure].each { |result| Yabeda.mal_sync.total.increment({ result: }, by: 0) }
end
