module Dashboard
  class SalesAnalyticsService
    def initialize(store:, start_date:, end_date:, top_n: 5)
      @store = store
      @start_date = start_date.to_date
      @end_date = end_date.to_date
      @top_n = top_n.to_i
    end

    def call
      aggregation = Reports::SalesAggregation.new(store: store, start_time: window_start_utc, end_time: window_end_utc)
      totals = aggregation.totals
      per_item_sales = aggregation.per_item_sales

      {
        total_sales_amount: totals[:total_sales_amount],
        total_orders_count: totals[:total_orders_count],
        total_items_sold: totals[:total_items_sold],
        daily_sales_trend: daily_sales_trend,
        top_items: decorate_item_rows(per_item_sales.sort_by { |r| -r[:quantity_sold] }.first(top_n)),
        unsold_items: unsold_items(per_item_sales)
      }
    end

    private

    attr_reader :store, :start_date, :end_date, :top_n

    def timezone
      @timezone ||= ActiveSupport::TimeZone[store.timezone] || ActiveSupport::TimeZone["UTC"]
    end

    def window_start_utc
      timezone.local(start_date.year, start_date.month, start_date.day).utc
    end

    def window_end_utc
      (timezone.local(end_date.year, end_date.month, end_date.day).end_of_day + 1.second).utc
    end

    def daily_sales_trend
      summary_map = store.daily_sales_summaries.where(business_date: start_date..end_date).index_by(&:business_date)
      (start_date..end_date).map do |date|
        summary = summary_map[date]
        {
          business_date: date,
          total_sales_amount: summary&.total_sales_amount || 0,
          total_orders_count: summary&.total_orders_count || 0,
          total_items_sold: summary&.total_items_sold || 0
        }
      end
    end

    def decorate_item_rows(rows)
      projection_names = store.menu_item_projections.where(id: rows.map { |r| r[:menu_item_projection_id] }).pluck(:id, :display_name).to_h
      rows.map do |row|
        {
          menu_item_projection_id: row[:menu_item_projection_id],
          name: projection_names[row[:menu_item_projection_id]],
          quantity_sold: row[:quantity_sold],
          total_sales_amount: row[:total_sales_amount]
        }
      end
    end

    def unsold_items(per_item_sales)
      sold_ids = per_item_sales.map { |r| r[:menu_item_projection_id] }.uniq
      store.menu_item_projections.where.not(id: sold_ids).order(:display_name).pluck(:id, :display_name).map do |id, display_name|
        { menu_item_projection_id: id, name: display_name }
      end
    end
  end
end
