module Reports
  class WeeklySalesReportGenerator
    def initialize(store:, week_start_date:)
      @store = store
      @week_start_date = week_start_date.to_date
    end

    def call
      ActiveRecord::Base.transaction do
        report = WeeklySalesReport.find_or_initialize_by(store: store, week_start_date: week_start_date)
        aggregation = SalesAggregation.new(store: store, start_time: window_start_utc, end_time: window_end_utc)

        totals = aggregation.totals
        report.assign_attributes(
          week_end_date: week_end_date,
          total_sales_amount: totals[:total_sales_amount],
          total_orders_count: totals[:total_orders_count],
          total_items_sold: totals[:total_items_sold],
          generated_at: Time.current
        )
        report.save!

        upsert_menu_item_sales!(report, aggregation.per_item_sales)
        report
      end
    end

    private

    attr_reader :store, :week_start_date

    def week_end_date
      week_start_date + 6.days
    end

    def window_start_utc
      timezone.local(week_start_date.year, week_start_date.month, week_start_date.day).utc
    end

    def window_end_utc
      timezone.local(week_end_date.year, week_end_date.month, week_end_date.day).end_of_day.utc + 1.second
    end

    def timezone
      @timezone ||= ActiveSupport::TimeZone[store.timezone] || ActiveSupport::TimeZone["UTC"]
    end

    def upsert_menu_item_sales!(report, per_item_sales)
      report.weekly_menu_item_sales.delete_all
      return if per_item_sales.empty?

      now = Time.current
      rows = per_item_sales.map do |entry|
        {
          weekly_sales_report_id: report.id,
          menu_item_projection_id: entry[:menu_item_projection_id],
          quantity_sold: entry[:quantity_sold],
          total_sales_amount: entry[:total_sales_amount],
          created_at: now,
          updated_at: now
        }
      end

      WeeklyMenuItemSale.insert_all(rows)
    end
  end
end
