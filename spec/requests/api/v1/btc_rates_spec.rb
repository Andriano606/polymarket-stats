require "swagger_helper"

RSpec.describe "Api::V1::BtcRates", type: :request do
  path "/api/v1/btc_rates/latest" do
    get "Returns the most recent BTC/USD rate" do
      tags "BTC Rates"
      produces "application/json"
      operationId "getLatestBtcRate"
      description "Retrieves the most recently stored BTC/USD exchange rate from the database. " \
                  "Rates are updated approximately every 5 seconds by a background job."

      response "200", "Latest BTC/USD rate" do
        schema "$ref" => "#/components/schemas/BtcRateResponse"

        before do
          BtcRate.create!(
            rate: 84250.12345678,
            source: "coingecko",
            fetched_at: Time.current
          )
        end

        run_test!
      end

      response "404", "No rate data available yet" do
        schema "$ref" => "#/components/schemas/ErrorResponse"

        before { BtcRate.delete_all }

        run_test!
      end
    end
  end
end
