require "net/http"

class TelegramNotifier
  TELEGRAM_API_URL = "https://api.telegram.org".freeze

  def initialize(bot_token:, http_adapter: Net::HTTP)
    @bot_token = bot_token
    @http_adapter = http_adapter
  end

  def deliver_flag(flag, chat_id:)
    return false if bot_token.blank? || chat_id.blank?

    uri = URI.parse("#{TELEGRAM_API_URL}/bot#{bot_token}/sendMessage")
    payload = {
      chat_id: chat_id,
      text: build_message(flag),
      disable_web_page_preview: true
    }

    request = Net::HTTP::Post.new(uri)
    request["Content-Type"] = "application/json"
    request.body = payload.to_json

    response = http_adapter.start(uri.host, uri.port, use_ssl: uri.scheme == "https") do |http|
      http.request(request)
    end

    response.is_a?(Net::HTTPSuccess)
  rescue StandardError => e
    Rails.logger.warn("telegram_notification_error flag_id=#{flag.id} error=#{e.class}: #{e.message}")
    false
  end

  private

  attr_reader :bot_token, :http_adapter

  def build_message(flag)
    store = flag.store
    rule = flag.anomaly_rule

    lines = []
    lines << "New anomaly detected"
    lines << "Store: #{store.name}"
    lines << "Rule: #{rule.name} (#{rule.rule_type})"
    lines << "Message: #{flag.message}"
    lines << "Occurred at: #{flag.triggered_at&.utc&.iso8601}"
    if flag.ingredient_tracker
      lines << "Ingredient: #{flag.ingredient_tracker.name}"
    end

    lines.compact.join("\n")
  end
end
