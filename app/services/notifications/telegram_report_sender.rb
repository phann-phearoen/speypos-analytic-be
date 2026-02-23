require "net/http"
require "openssl"

module Notifications
  class TelegramReportSender
    TELEGRAM_API_URL = "https://api.telegram.org".freeze

    def initialize(weekly_sales_report:, http_adapter: Net::HTTP)
      @weekly_sales_report = weekly_sales_report
      @http_adapter = http_adapter
    end

    def call
      setting = weekly_sales_report.store.setting
      unless setting&.telegram_configured?
        Rails.logger.info("telegram_report_skipped store_id=#{weekly_sales_report.store_id} report_id=#{weekly_sales_report.id} reason=telegram_not_configured")
        return false
      end

      bot_token = ENV.fetch("TELEGRAM_BOT_TOKEN", nil)
      if bot_token.blank?
        Rails.logger.warn("telegram_report_skipped store_id=#{weekly_sales_report.store_id} report_id=#{weekly_sales_report.id} reason=missing_bot_token")
        return false
      end

      uri = URI.parse("#{TELEGRAM_API_URL}/bot#{bot_token}/sendMessage")
      payload = {
        chat_id: setting.telegram_chat_id,
        text: message_body,
        parse_mode: "Markdown"
      }

      request = Net::HTTP::Post.new(uri)
      request["Content-Type"] = "application/json"
      request.body = payload.to_json

      response = http_adapter.start(uri.host, uri.port, **http_start_options(uri)) do |http|
        http.request(request)
      end
      if response.is_a?(Net::HTTPSuccess)
        Rails.logger.info("telegram_report_delivered store_id=#{weekly_sales_report.store_id} report_id=#{weekly_sales_report.id} response_code=#{response.code}")
        return true
      end

      Rails.logger.warn("telegram_report_delivery_failed store_id=#{weekly_sales_report.store_id} report_id=#{weekly_sales_report.id} response_code=#{response.code} response_body=#{response.body}")

      false
    rescue StandardError => e
      Rails.logger.error("telegram_weekly_report_error store_id=#{weekly_sales_report.store_id} report_id=#{weekly_sales_report.id} error=#{e.class}: #{e.message}")
      false
    end

    private

    attr_reader :weekly_sales_report, :http_adapter

    def http_start_options(uri)
      options = { use_ssl: uri.scheme == "https" }
      return options unless options[:use_ssl]

      ca_file = ENV["TELEGRAM_SSL_CA_FILE"].presence
      if ca_file.present?
        options[:verify_mode] = OpenSSL::SSL::VERIFY_PEER
        options[:ca_file] = ca_file
      elsif disable_ssl_verify_for_telegram?
        options[:verify_mode] = OpenSSL::SSL::VERIFY_NONE
        Rails.logger.warn("telegram_ssl_verification_disabled env=development store_id=#{weekly_sales_report.store_id} report_id=#{weekly_sales_report.id}")
      end

      options
    end

    def disable_ssl_verify_for_telegram?
      return false unless Rails.env.development?

      ActiveModel::Type::Boolean.new.cast(ENV["TELEGRAM_DISABLE_SSL_VERIFY"])
    end

    def message_body
      top_items = weekly_sales_report.weekly_menu_item_sales.order(quantity_sold: :desc, id: :asc).limit(5)
      bottom_items = weekly_sales_report.weekly_menu_item_sales.where("quantity_sold > 0").order(quantity_sold: :asc, id: :asc).limit(5)
      sold_ids = weekly_sales_report.weekly_menu_item_sales.pluck(:menu_item_projection_id)
      unsold_items = weekly_sales_report.store.menu_item_projections.where.not(id: sold_ids).order(:display_name).limit(10)

      lines = []
      lines << "📊 *Weekly Sales Summary*"
      lines << "Week: #{weekly_sales_report.week_start_date} → #{weekly_sales_report.week_end_date}"
      lines << ""
      lines << "Total Sales: $#{format_amount(weekly_sales_report.total_sales_amount)}"
      lines << "Orders: #{weekly_sales_report.total_orders_count}"
      lines << "Items Sold: #{weekly_sales_report.total_items_sold}"
      lines << ""
      lines << "🔥 *Top 5*"
      lines.concat(format_ranked_lines(top_items))
      lines << ""
      lines << "⚠️ *Bottom 5*"
      lines.concat(format_ranked_lines(bottom_items))
      lines << ""
      lines << "🚫 *Unsold Items*"
      if unsold_items.any?
        unsold_items.each { |item| lines << "- #{item.display_name}" }
      else
        lines << "- None"
      end
      lines.join("\n")
    end

    def format_ranked_lines(entries)
      return ["- None"] if entries.empty?

      projection_names = weekly_sales_report.store.menu_item_projections.where(id: entries.map(&:menu_item_projection_id)).pluck(:id, :display_name).to_h
      entries.each_with_index.map do |entry, index|
        "#{index + 1}. #{projection_names[entry.menu_item_projection_id]} – Qty #{entry.quantity_sold}"
      end
    end

    def format_amount(value)
      format("%.2f", value.to_f)
    end
  end
end
