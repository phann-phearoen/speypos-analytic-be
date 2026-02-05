ActiveSupport::Notifications.subscribe(/\Aingest\./) do |event, started, finished, _id, payload|
  duration_ms = ((finished - started) * 1000).round(1)
  log_payload = payload.merge(event: event, duration_ms: duration_ms).compact
  Rails.logger.info(log_payload.to_json)
end
