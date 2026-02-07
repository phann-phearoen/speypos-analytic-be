module ApiResponse
  extend ActiveSupport::Concern

  private

  def render_success(data = nil, status: :ok, meta: {})
    render json: { data: data, meta: request_meta(meta) }, status: status
  end

  def render_error(code:, message:, status:, details: nil, meta: {})
    error_payload = { code: code, message: message }
    error_payload[:details] = details if details.present?

    render json: { errors: [error_payload], meta: request_meta(meta) }, status: status
  end

  def request_meta(extra = {})
    { request_id: correlation_id }.merge(extra.compact)
  end
end
