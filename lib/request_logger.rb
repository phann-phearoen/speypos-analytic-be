require "securerandom"

class RequestLogger
  def initialize(app)
    @app = app
  end

  def call(env)
    request = ActionDispatch::Request.new(env)
    correlation_id = request.headers["X-Correlation-Id"].presence || request.request_id || SecureRandom.uuid
    env["action_dispatch.request_id"] ||= correlation_id

    start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    status, headers, response = @app.call(env)
    duration_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - start) * 1000).round(1)

    headers["X-Correlation-Id"] ||= correlation_id

    log_payload = {
      type: "request",
      method: request.request_method,
      path: request.fullpath,
      status: status,
      duration_ms: duration_ms,
      request_id: env["action_dispatch.request_id"],
      correlation_id: correlation_id,
      store_id: request.params["store_id"],
      actor_type: env["current_actor_type"],
      actor_id: env["current_actor_id"]
    }.compact

    Rails.logger.info(log_payload.to_json)

    [status, headers, response]
  end
end
