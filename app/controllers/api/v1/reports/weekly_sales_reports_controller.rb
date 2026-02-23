module Api
  module V1
    module Reports
      class WeeklySalesReportsController < ApplicationController
        before_action :authenticate_user!
        before_action :set_store
        before_action -> { require_store_member!(@store) }, only: %i[index show]
        before_action -> { require_store_owner!(@store) }, only: :trigger
        before_action :set_report, only: :show

        def index
          reports = @store.weekly_sales_reports.order(week_start_date: :desc)
          paginated, pagination = paginate(reports)

          render_success(
            { weekly_sales_reports: paginated.map { |report| base_payload(report) } },
            status: :ok,
            meta: { pagination: pagination, required_role: "member", allowed_actions: %w[list show] }
          )
        end

        def show
          render_success(
            detailed_payload(@report),
            status: :ok,
            meta: { required_role: "member", allowed_actions: %w[show] }
          )
        end

        def trigger
          report = ::Reports::WeeklySalesReportGenerator.new(
            store: @store,
            week_start_date: target_week_start_date
          ).call

          if @store.setting&.telegram_configured?
            ::Notifications::TelegramReportSender.new(weekly_sales_report: report).call
          end

          render_success(
            base_payload(report),
            status: :ok,
            meta: { required_role: "owner", allowed_actions: %w[trigger] }
          )
        rescue ArgumentError
          render_error(
            code: "invalid_week_start_date",
            message: "Validation failed",
            details: ["week_start_date must be a valid YYYY-MM-DD date"],
            status: :unprocessable_entity
          )
        end

        private

        def set_store
          @store = Store.find(params[:store_id])
        end

        def set_report
          @report = @store.weekly_sales_reports.find(params[:id])
        end

        def target_week_start_date
          return previous_week_start_date if params[:week_start_date].blank?

          week_start_date = Date.iso8601(params[:week_start_date])
          raise ArgumentError unless week_start_date.monday?

          week_start_date
        end

        def previous_week_start_date
          local_date = Time.current.in_time_zone(store_timezone).to_date
          local_date.beginning_of_week(:monday) - 7.days
        end

        def store_timezone
          ActiveSupport::TimeZone[@store.timezone] || ActiveSupport::TimeZone["UTC"]
        end

        def base_payload(report)
          {
            id: report.id,
            store_id: report.store_id,
            week_start_date: report.week_start_date,
            week_end_date: report.week_end_date,
            total_sales_amount: report.total_sales_amount,
            total_orders_count: report.total_orders_count,
            total_items_sold: report.total_items_sold,
            generated_at: report.generated_at
          }
        end

        def detailed_payload(report)
          item_sales = report.weekly_menu_item_sales.includes(:menu_item_projection)
          top_items = item_sales.sort_by { |entry| -entry.quantity_sold }.first(5)
          bottom_items = item_sales.select { |entry| entry.quantity_sold.positive? }.sort_by(&:quantity_sold).first(5)
          sold_ids = item_sales.map(&:menu_item_projection_id)
          unsold = @store.menu_item_projections.where.not(id: sold_ids).order(:display_name)

          base_payload(report).merge(
            top_items: to_item_payload(top_items),
            bottom_items: to_item_payload(bottom_items),
            unsold_items: unsold.map { |projection| { menu_item_projection_id: projection.id, name: projection.display_name } }
          )
        end

        def to_item_payload(entries)
          entries.map do |entry|
            {
              menu_item_projection_id: entry.menu_item_projection_id,
              name: entry.menu_item_projection.display_name,
              quantity_sold: entry.quantity_sold,
              total_sales_amount: entry.total_sales_amount
            }
          end
        end
      end
    end
  end
end
