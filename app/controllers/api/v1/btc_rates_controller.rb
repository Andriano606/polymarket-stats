module Api
  module V1
    class BtcRatesController < ApplicationController
      # GET /api/v1/btc_rates/latest
      # Returns the most recently stored BTC/USD exchange rate.
      def latest
        rate = BtcRate.latest

        if rate
          render json: {
            data: {
              id: rate.id,
              type: "btc_rate",
              attributes: {
                rate: rate.rate.to_s,
                source: rate.source,
                fetched_at: rate.fetched_at.iso8601,
                created_at: rate.created_at.iso8601
              }
            }
          }, status: :ok
        else
          render json: { error: "No BTC rate data available yet" }, status: :not_found
        end
      end
    end
  end
end
