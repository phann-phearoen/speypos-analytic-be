class GenerateWeeklySalesReportJob < ApplicationJob
  queue_as :default

  def perform(reference_time = Time.current)
    Store.find_each do |store|
      zone = ActiveSupport::TimeZone[store.timezone] || ActiveSupport::TimeZone["UTC"]
      local_time = reference_time.in_time_zone(zone)
      setting = store.setting
      if setting.present?
        next unless setting.weekly_report_scheduled_for?(local_time)
      else
        next unless local_time.wday == StoreSetting::WEEKLY_REPORT_DAYS.index(StoreSetting::DEFAULT_WEEKLY_REPORT_DAY)
        next unless local_time.hour == 9 && local_time.min.zero?
      end

      week_start = local_time.to_date.beginning_of_week(:monday) - 7.days
      report = Reports::WeeklySalesReportGenerator.new(store: store, week_start_date: week_start).call

      if setting&.telegram_configured?
        Notifications::TelegramReportSender.new(weekly_sales_report: report).call
      end
    end
  end
end
