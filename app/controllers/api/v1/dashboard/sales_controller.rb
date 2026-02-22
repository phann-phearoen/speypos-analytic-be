module Api
  module V1
    module Dashboard
      class SalesController < ApplicationController
        before_action :authenticate_user!
        before_action :set_store
        before_action -> { require_store_member!(@store) }

        def index
          start_date = Date.parse(params.require(:start_date))
          end_date = Date.parse(params.require(:end_date))
          top_n = params[:top_n].presence || 5

          result = ::Dashboard::SalesAnalyticsService.new(
            store: @store,
            start_date: start_date,
            end_date: end_date,
            top_n: top_n
          ).call

          render_success(result, status: :ok, meta: { required_role: "member", allowed_actions: %w[view] })
        rescue ArgumentError
          render_error(code: "invalid_date", message: "start_date and end_date must be valid dates", status: :unprocessable_entity)
        end

        private

        def set_store
          @store = Store.find(params[:store_id])
        end
      end
    end
  end
end
