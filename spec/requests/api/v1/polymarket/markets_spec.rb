require "swagger_helper"

RSpec.describe "Api::V1::Polymarket::Markets", type: :request do
  # Shared test fixtures ─────────────────────────────────────────────────────
  let!(:event) do
    PolymarketEvent.create!(
      polymarket_id: "evt-001",
      title: "Will BTC exceed $100k in 2025?",
      description: "Resolves YES if BTC closes above $100,000 on any day in 2025.",
      active: true,
      closed: false,
      end_date: Time.current + 48.hours,
      slug: "btc-100k-2025"
    )
  end

  let!(:high_prob_market) do
    PolymarketMarket.create!(
      polymarket_event: event,
      polymarket_id: "mkt-001",
      question: "Will BTC exceed $100k in 2025?",
      slug: "btc-100k-2025-market",
      condition_id: "0xabc001",
      outcomes: %w[Yes No],
      outcome_prices: %w[0.92 0.08],
      liquidity: 50_000,
      volume: 250_000,
      active: true,
      closed: false
    )
  end

  let!(:low_prob_market) do
    PolymarketMarket.create!(
      polymarket_event: event,
      polymarket_id: "mkt-002",
      question: "Will BTC exceed $200k in 2025?",
      slug: "btc-200k-2025-market",
      condition_id: "0xabc002",
      outcomes: %w[Yes No],
      outcome_prices: %w[0.05 0.95],
      liquidity: 8_000,
      volume: 20_000,
      active: true,
      closed: false
    )
  end

  let!(:inactive_market) do
    PolymarketMarket.create!(
      polymarket_event: event,
      polymarket_id: "mkt-003",
      question: "Closed market — should never appear",
      slug: "closed-market",
      condition_id: "0xabc003",
      outcomes: %w[Yes No],
      outcome_prices: %w[0.99 0.01],
      liquidity: 100_000,
      volume: 500_000,
      active: false,
      closed: true
    )
  end

  # A second event that ends 30 days from now — used by end_before tests
  let!(:far_future_event) do
    PolymarketEvent.create!(
      polymarket_id: "evt-002",
      title: "Far future event",
      active: true,
      closed: false,
      end_date: Time.current + 30.days,
      slug: "far-future-event"
    )
  end

  let!(:far_future_market) do
    PolymarketMarket.create!(
      polymarket_event: far_future_event,
      polymarket_id: "mkt-004",
      question: "Will something happen in 30 days?",
      slug: "far-future-market",
      condition_id: "0xabc004",
      outcomes: %w[Yes No],
      outcome_prices: %w[0.80 0.20],
      liquidity: 5_000,
      volume: 10_000,
      active: true,
      closed: false
    )
  end

  # ───────────────────────────────────────────────────────────────────────────

  path "/api/v1/polymarket/markets" do
    get "List Polymarket markets with filtering" do
      tags        "Polymarket Markets"
      produces    "application/json"
      operationId "listPolymarketMarkets"
      description <<~DESC
        Returns a paginated list of active Polymarket markets.
        Apply filters to surface "safe bet" opportunities — markets where
        the Yes outcome price is near 1.0 (high certainty) combined with
        strong liquidity.

        Probability values are on a 0–1 scale (e.g. `0.90` = 90%).
        Liquidity and volume are in USDC.
      DESC

      # ── Pagination ─────────────────────────────────────────────────────
      parameter name: :page, in: :query, type: :integer, required: false,
                description: "Page number (default: 1)", example: 1
      parameter name: :limit, in: :query, type: :integer, required: false,
                description: "Items per page (default: 25, max: 100)", example: 25

      # ── Probability ────────────────────────────────────────────────────
      parameter name: :min_probability, in: :query, schema: { type: :number, format: :float },
                required: false,
                description: "Minimum Yes-outcome probability (0–1). " \
                             "E.g. `0.90` returns only markets with ≥90% Yes probability.",
                example: 0.90
      parameter name: :max_probability, in: :query, schema: { type: :number, format: :float },
                required: false,
                description: "Maximum Yes-outcome probability (0–1). " \
                             "Combined with min_probability to target a specific probability range.",
                example: 0.99

      # ── Liquidity & Volume ─────────────────────────────────────────────
      parameter name: :min_liquidity, in: :query, schema: { type: :number, format: :float },
                required: false,
                description: "Minimum total liquidity in USDC.",
                example: 1000.0
      parameter name: :min_volume, in: :query, schema: { type: :number, format: :float },
                required: false,
                description: "Minimum total traded volume in USDC.",
                example: 5000.0

      # ── Time to Maturity ───────────────────────────────────────────────
      parameter name: :ends_within_hours, in: :query, schema: { type: :number, format: :float },
                required: false,
                description: "Return only markets whose parent event ends within the next N hours.",
                example: 48
      parameter name: :end_before, in: :query, type: :string, format: "date-time",
                required: false,
                description: "Return only markets whose parent event ends before this ISO 8601 datetime.",
                example: "2025-12-31T23:59:59Z"

      # ── Sorting ────────────────────────────────────────────────────────
      parameter name: :sort_by, in: :query, type: :string, required: false,
                description: "Sort field. One of: `liquidity` (default), `volume`, `end_date`.",
                enum: %w[liquidity volume end_date], example: "liquidity"
      parameter name: :sort_order, in: :query, type: :string, required: false,
                description: "Sort direction. One of: `asc`, `desc` (default).",
                enum: %w[asc desc], example: "desc"

      # ── Responses ──────────────────────────────────────────────────────
      response "200", "Paginated list of active markets" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        context "default (no filters)" do
          run_test! do |response|
            json = JSON.parse(response.body)
            # 3 active markets: high_prob_market, low_prob_market, far_future_market
            expect(json["data"].size).to eq(3)
            expect(json["data"].map { |m| m["id"] }).not_to include(inactive_market.polymarket_id)
            expect(json["meta"]["total"]).to eq(3)
          end
        end
      end

      response "200", "Filtered by min_probability" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        let(:min_probability) { 0.90 }

        run_test! do |response|
          json = JSON.parse(response.body)
          ids = json["data"].map { |m| m["id"] }
          expect(ids).to include(high_prob_market.polymarket_id)
          expect(ids).not_to include(low_prob_market.polymarket_id)
        end
      end

      response "200", "Filtered by min_liquidity" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        let(:min_liquidity) { 10_000 }

        run_test! do |response|
          json = JSON.parse(response.body)
          ids = json["data"].map { |m| m["id"] }
          expect(ids).to include(high_prob_market.polymarket_id)
          expect(ids).not_to include(low_prob_market.polymarket_id)
        end
      end

      response "200", "Filtered by ends_within_hours — returns markets ending soon" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        let(:ends_within_hours) { 72 }

        run_test! do |response|
          json = JSON.parse(response.body)
          expect(json["meta"]["total"]).to eq(2)
        end
      end

      response "200", "Filtered by end_before — excludes markets whose event ends after the cutoff" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        # Cutoff sits between `event` (ends in 48h) and `far_future_event` (ends in 30 days)
        let(:end_before) { (Time.current + 72.hours).iso8601 }

        run_test! do |response|
          json    = JSON.parse(response.body)
          ids     = json["data"].map { |m| m["id"] }

          # Markets belonging to the near event (end_date ~48h from now) are within cutoff
          expect(ids).to include(high_prob_market.polymarket_id, low_prob_market.polymarket_id)

          # Market belonging to the far-future event (end_date ~30 days out) is excluded
          expect(ids).not_to include(far_future_market.polymarket_id)

          # Confirm via meta count: 2 near markets, not 3
          expect(json["meta"]["total"]).to eq(2)
        end
      end

      response "200", "Empty result when no markets match filters" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        let(:min_liquidity) { 999_999_999 }

        run_test! do |response|
          json = JSON.parse(response.body)
          expect(json["data"]).to be_empty
          expect(json["meta"]["total"]).to eq(0)
        end
      end
    end
  end
end
