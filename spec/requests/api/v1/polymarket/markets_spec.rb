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
      closed: false,
      accepting_orders: true,
      restricted: false
    )
  end

  # "No" token is at 0.95 — this market IS a safe bet under the universal filter.
  let!(:no_token_safe_bet_market) do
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
      closed: false,
      accepting_orders: true,
      restricted: false
    )
  end

  # Neither outcome qualifies as a safe bet — used to verify probability filter exclusion.
  let!(:no_safe_bet_market) do
    PolymarketMarket.create!(
      polymarket_event: event,
      polymarket_id: "mkt-005",
      question: "Will BTC hit $500k in 2025?",
      slug: "btc-500k-2025-market",
      condition_id: "0xabc005",
      outcomes: %w[Yes No],
      outcome_prices: %w[0.40 0.60],
      liquidity: 3_000,
      volume: 7_000,
      active: true,
      closed: false,
      accepting_orders: true,
      restricted: false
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
      closed: true,
      accepting_orders: false,
      restricted: false
    )
  end

  # Frozen order book — active but not tradeable
  let!(:non_tradeable_market) do
    PolymarketMarket.create!(
      polymarket_event: event,
      polymarket_id: "mkt-006",
      question: "Will BTC hit $150k (order book frozen)?",
      slug: "btc-150k-frozen-market",
      condition_id: "0xabc006",
      outcomes: %w[Yes No],
      outcome_prices: %w[0.70 0.30],
      liquidity: 12_000,
      volume: 30_000,
      active: true,
      closed: false,
      accepting_orders: false,
      restricted: false
    )
  end

  # Legally restricted — active but not tradeable
  let!(:restricted_market) do
    PolymarketMarket.create!(
      polymarket_event: event,
      polymarket_id: "mkt-007",
      question: "Will BTC hit $120k (restricted)?",
      slug: "btc-120k-restricted-market",
      condition_id: "0xabc007",
      outcomes: %w[Yes No],
      outcome_prices: %w[0.85 0.15],
      liquidity: 9_000,
      volume: 18_000,
      active: true,
      closed: false,
      accepting_orders: true,
      restricted: true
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
      closed: false,
      accepting_orders: true,
      restricted: false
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
        **any** outcome (Yes, No, or a categorical option) has a probability
        near 1.0 (high certainty) combined with strong liquidity.

        By default only **tradeable** markets are returned (order book open and
        not legally restricted). Pass `only_tradeable=false` to include all
        active/non-closed markets regardless of trading availability.

        Probability values are on a 0–1 scale (e.g. `0.90` = 90%).
        Liquidity and volume are in USDC.
      DESC

      # ── Pagination ─────────────────────────────────────────────────────
      parameter name: :page, in: :query, type: :integer, required: false,
                description: "Page number (default: 1)", example: 1
      parameter name: :limit, in: :query, type: :integer, required: false,
                description: "Items per page (default: 25, max: 100)", example: 25

      # ── Trading availability ────────────────────────────────────────────
      parameter name: :only_tradeable, in: :query, schema: { type: :boolean },
                required: false,
                description: "When `true` (default), returns only markets where " \
                             "`accepting_orders` is `true` and `restricted` is `false`. " \
                             "Set to `false` to include all active/non-closed markets " \
                             "regardless of order-book status.",
                example: true

      # ── Probability ────────────────────────────────────────────────────
      parameter name: :min_probability, in: :query, schema: { type: :number, format: :float },
                required: false,
                description: "Minimum outcome probability (0–1). Checks **all** outcomes " \
                             "(Yes, No, or any categorical option). " \
                             "E.g. `0.90` returns markets where at least one outcome has ≥90% probability.",
                example: 0.90
      parameter name: :max_probability, in: :query, schema: { type: :number, format: :float },
                required: false,
                description: "Maximum outcome probability (0–1). Returns markets where at least one " \
                             "outcome is at or below this threshold. " \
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

        context "default (no filters) — only tradeable markets" do
          run_test! do |response|
            json = JSON.parse(response.body)
            ids  = json["data"].map { |m| m["id"] }
            # 5 tradeable markets: high_prob, no_token_safe_bet, no_safe_bet,
            #                      far_future, restricted_market (restricted is geo-only,
            #                      not a server-side filter — accepting_orders: true)
            expect(json["meta"]["total"]).to eq(5)
            # Frozen order book is excluded
            expect(ids).not_to include(non_tradeable_market.polymarket_id)
            # Inactive/closed is excluded
            expect(ids).not_to include(inactive_market.polymarket_id)
            # Geo-restricted but open order book IS included
            expect(ids).to include(restricted_market.polymarket_id)
            # Response includes the new status fields
            market = json["data"].find { |m| m["id"] == high_prob_market.polymarket_id }
            expect(market["accepting_orders"]).to be(true)
            expect(market["restricted"]).to be(false)
          end
        end
      end

      response "200", "only_tradeable=false — includes markets with frozen order books" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        let(:only_tradeable) { false }

        run_test! do |response|
          json = JSON.parse(response.body)
          ids  = json["data"].map { |m| m["id"] }
          # All 6 active/non-closed markets are returned (including frozen order book)
          expect(json["meta"]["total"]).to eq(6)
          expect(ids).to include(non_tradeable_market.polymarket_id)
          expect(ids).not_to include(inactive_market.polymarket_id)
        end
      end

      response "200", "Filtered by min_probability — matches any high-probability outcome" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        let(:min_probability) { 0.90 }

        run_test! do |response|
          json = JSON.parse(response.body)
          ids = json["data"].map { |m| m["id"] }
          # high_prob_market: Yes=0.92 → included
          expect(ids).to include(high_prob_market.polymarket_id)
          # no_token_safe_bet_market: No=0.95 → included (the "No" outcome triggers the match)
          expect(ids).to include(no_token_safe_bet_market.polymarket_id)
          # no_safe_bet_market: max outcome is 0.60 → excluded
          expect(ids).not_to include(no_safe_bet_market.polymarket_id)
          # far_future_market: max outcome is 0.80 → excluded
          expect(ids).not_to include(far_future_market.polymarket_id)
        end
      end

      response "200", "Filtered by min_liquidity" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        let(:min_liquidity) { 10_000 }

        run_test! do |response|
          json = JSON.parse(response.body)
          ids = json["data"].map { |m| m["id"] }
          expect(ids).to include(high_prob_market.polymarket_id)
          expect(ids).not_to include(no_token_safe_bet_market.polymarket_id)
        end
      end

      response "200", "Filtered by ends_within_hours — returns markets ending soon" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        let(:ends_within_hours) { 72 }

        run_test! do |response|
          json = JSON.parse(response.body)
          # 4 tradeable markets on the near event: high_prob, no_token_safe_bet,
          #   no_safe_bet, restricted_market (geo-restricted but order book open)
          expect(json["meta"]["total"]).to eq(4)
        end
      end

      response "200", "Filtered by end_before — excludes markets whose event ends after the cutoff" do
        schema "$ref" => "#/components/schemas/PolymarketMarketsResponse"

        # Cutoff sits between `event` (ends in 48h) and `far_future_event` (ends in 30 days)
        let(:end_before) { (Time.current + 72.hours).iso8601 }

        run_test! do |response|
          json    = JSON.parse(response.body)
          ids     = json["data"].map { |m| m["id"] }

          # Tradeable markets belonging to the near event are within cutoff
          expect(ids).to include(
            high_prob_market.polymarket_id,
            no_token_safe_bet_market.polymarket_id,
            no_safe_bet_market.polymarket_id,
            restricted_market.polymarket_id
          )

          # Market belonging to the far-future event is excluded
          expect(ids).not_to include(far_future_market.polymarket_id)

          # Confirm via meta count: 4 near tradeable markets, not 5
          expect(json["meta"]["total"]).to eq(4)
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
