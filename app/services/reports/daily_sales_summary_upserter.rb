module Reports
  class DailySalesSummaryUpserter
    def initialize(store:, occurred_at:)
      @store = store
      @occurred_at = occurred_at
    end

    def call
      business_date = occurred_at.in_time_zone(timezone).to_date
      start_time = timezone.local(business_date.year, business_date.month, business_date.day).utc
      end_time = (timezone.local(business_date.year, business_date.month, business_date.day).end_of_day + 1.second).utc

      aggregation = SalesAggregation.new(store: store, start_time: start_time, end_time: end_time)
      totals = aggregation.totals

      summary = DailySalesSummary.find_or_initialize_by(store: store, business_date: business_date)
      summary.assign_attributes(
        total_sales_amount: totals[:total_sales_amount],
        total_orders_count: totals[:total_orders_count],
        total_items_sold: totals[:total_items_sold]
      )
      summary.save!
      summary
    end

    private

    attr_reader :store, :occurred_at

    def timezone
      @timezone ||= ActiveSupport::TimeZone[store.timezone] || ActiveSupport::TimeZone["UTC"]
    end
  end
end
