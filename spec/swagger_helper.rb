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
          },

          # ── Polymarket Markets ──────────────────────────────────────────────
          PolymarketEventSummary: {
            type: :object,
            properties: {
              id:          { type: :string, example: "0xabc123",
                             description: "Polymarket event ID" },
              title:       { type: :string, example: "Will X happen before 2025?" },
              description: { type: :string, nullable: true,
                             example: "Market resolves YES if X occurs before Jan 1 2025" },
              end_date:    { type: :string, format: "date-time", nullable: true,
                             example: "2025-01-01T00:00:00Z" },
              slug:        { type: :string, nullable: true, example: "will-x-happen" }
            },
            required: %w[id title]
          },

          PolymarketMarketItem: {
            type: :object,
            properties: {
              id:             { type: :string, example: "0xdef456",
                                description: "Polymarket market condition ID" },
              question:       { type: :string, example: "Will X happen?" },
              slug:           { type: :string, nullable: true, example: "will-x-happen-market" },
              condition_id:   { type: :string, nullable: true, example: "0xabc..." },
              outcomes:       { type: :array, items: { type: :string },
                                example: %w[Yes No] },
              outcome_prices: { type: :array, items: {},
                                example: %w[0.96 0.04],
                                description: "Probability prices for each outcome (0–1 scale). " \
                                             "May be strings (e.g. \"0.96\") or objects in some markets." },
              liquidity:      { type: :string, nullable: true, example: "15234.50",
                                description: "Total liquidity in USDC" },
              volume:         { type: :string, nullable: true, example: "98450.00",
                                description: "Total traded volume in USDC" },
              active:           { type: :boolean, example: true },
              closed:           { type: :boolean, example: false },
              accepting_orders: {
                type: :boolean, example: true,
                description: "Whether the order book is currently open. " \
                             "`false` means the market is frozen — no trades can be placed."
              },
              restricted: {
                type: :boolean, example: false,
                description: "Whether the market is legally restricted in certain jurisdictions."
              },
              event:          { "$ref" => "#/components/schemas/PolymarketEventSummary" }
            },
            required: %w[id question outcomes outcome_prices active closed accepting_orders restricted event]
          },

          PagyMeta: {
            type: :object,
            properties: {
              total: { type: :integer, example: 342,
                       description: "Total number of records matching the filters" },
              page:  { type: :integer, example: 1,
                       description: "Current page number" },
              limit: { type: :integer, example: 25,
                       description: "Items returned per page" },
              pages: { type: :integer, example: 14,
                       description: "Total number of pages" },
              next:  { type: :integer, nullable: true, example: 2,
                       description: "Next page number, null on last page" },
              prev:  { type: :integer, nullable: true, example: nil,
                       description: "Previous page number, null on first page" }
            },
            required: %w[total page limit pages]
          },

          PolymarketMarketsResponse: {
            type: :object,
            properties: {
              data: { type: :array, items: { "$ref" => "#/components/schemas/PolymarketMarketItem" } },
              meta: { "$ref" => "#/components/schemas/PagyMeta" }
            },
            required: %w[data meta]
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
