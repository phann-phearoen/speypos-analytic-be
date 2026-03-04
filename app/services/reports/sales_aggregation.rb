module Reports
  class SalesAggregation
    def initialize(store:, start_time:, end_time:)
      @store = store
      @start_time = start_time
      @end_time = end_time
    end

    def totals
      {
        total_sales_amount: order_events.sum("COALESCE(CAST(json_extract(payload, '$.total') AS REAL), 0)"),
        total_orders_count: order_events.count,
        total_items_sold: items_sold_count
      }
    end

    def per_item_sales
      rows = ActiveRecord::Base.connection.exec_query(per_item_sales_sql)
      rows.map do |row|
        {
          menu_item_projection_id: row["menu_item_projection_id"].to_i,
          quantity_sold: row["quantity_sold"].to_i,
          total_sales_amount: BigDecimal(row["total_sales_amount"].to_s)
        }
      end
    end

    private

    attr_reader :store, :start_time, :end_time

    def order_events
      store.events.where(event_type: "ORDER_CREATED").where("occurred_at >= ? AND occurred_at < ?", start_time, end_time)
    end

    def items_sold_count
      ActiveRecord::Base.connection.select_value(items_sold_sql).to_i
    end

    def items_sold_sql
      <<~SQL
        SELECT COALESCE(SUM(COALESCE(CAST(json_extract(item.value, '$.quantity') AS INTEGER), 1)), 0) AS items_sold
        FROM events e
        JOIN json_each(e.payload, '$.items') item
        WHERE e.store_id = #{store.id}
          AND e.event_type = 'ORDER_CREATED'
          AND e.occurred_at >= #{quoted_time(start_time)}
          AND e.occurred_at < #{quoted_time(end_time)}
      SQL
    end

    def per_item_sales_sql
      <<~SQL
        SELECT
          p.id AS menu_item_projection_id,
          COALESCE(SUM(COALESCE(CAST(json_extract(item.value, '$.quantity') AS INTEGER), 1)), 0) AS quantity_sold,
          COALESCE(SUM(
            COALESCE(
              CAST(json_extract(item.value, '$.total_price') AS REAL),
              COALESCE(CAST(json_extract(item.value, '$.unit_price') AS REAL), 0) * COALESCE(CAST(json_extract(item.value, '$.quantity') AS REAL), 1),
              0
            )
          ), 0) AS total_sales_amount
        FROM events e
        JOIN json_each(e.payload, '$.items') item
        JOIN menu_item_projections p
          ON p.store_id = e.store_id
         AND p.projection_type = 'menu_item'
         AND p.external_menu_item_id = COALESCE(
              CAST(json_extract(item.value, '$.menu_item_id') AS TEXT),
              CAST(json_extract(item.value, '$.external_menu_item_id') AS TEXT)
            )
        WHERE e.store_id = #{store.id}
          AND e.event_type = 'ORDER_CREATED'
          AND e.occurred_at >= #{quoted_time(start_time)}
          AND e.occurred_at < #{quoted_time(end_time)}
        GROUP BY p.id
      SQL
    end

    def quoted_time(time)
      ActiveRecord::Base.connection.quote(time)
    end
  end
end
