require "rails_helper"

RSpec.configure do |config|
  config.openapi_root = Rails.root.join("swagger").to_s

  config.openapi_specs = {
    "v1/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "Polymarket Stats API V1",
        version: "v1",
        description: "Real-time BTC/USD rate tracking API. " \
                     "Rates are fetched every 5 seconds and stored in the database."
      },
      paths: {},
      components: {
        schemas: {
          BtcRateAttributes: {
            type: :object,
            properties: {
              rate:       { type: :string, example: "84250.12345678",
                            description: "BTC/USD rate as a decimal string (avoids float precision loss)" },
              source:     { type: :string, example: "coingecko",
                            description: "Price data source identifier" },
              fetched_at: { type: :string, format: "date-time",
                            description: "When the price was fetched from the external API" },
              created_at: { type: :string, format: "date-time",
                            description: "When the record was created in the database" }
            },
            required: %w[rate source fetched_at created_at]
          },
          BtcRateData: {
            type: :object,
            properties: {
              id:         { type: :integer, example: 42 },
              type:       { type: :string, example: "btc_rate" },
              attributes: { "$ref" => "#/components/schemas/BtcRateAttributes" }
            },
            required: %w[id type attributes]
          },
          BtcRateResponse: {
            type: :object,
            properties: {
              data: { "$ref" => "#/components/schemas/BtcRateData" }
            },
            required: %w[data]
          },
          ErrorResponse: {
            type: :object,
            properties: {
              error: { type: :string, example: "No BTC rate data available yet" }
            },
            required: %w[error]
          }
        }
      },
      servers: [
        {
          url: "http://localhost:3000",
          description: "Development server"
        }
      ]
    }
  }

  config.openapi_format = :yaml
end
