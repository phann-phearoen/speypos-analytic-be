class GenerateWeeklySalesReportJob < ApplicationJob
  queue_as :default

  def perform(reference_time = Time.current)
    Store.find_each do |store|
      zone = ActiveSupport::TimeZone[store.timezone] || ActiveSupport::TimeZone["UTC"]
      local_time = reference_time.in_time_zone(zone)
      next unless local_time.monday? && local_time.hour == 2

      week_start = local_time.to_date.beginning_of_week(:monday) - 7.days
      report = Reports::WeeklySalesReportGenerator.new(store: store, week_start_date: week_start).call

      if store.notification_setting&.telegram_configured?
        Notifications::TelegramReportSender.new(weekly_sales_report: report).call
      end
    end
  end
end
