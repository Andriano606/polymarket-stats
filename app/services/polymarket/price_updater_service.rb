module Polymarket
  class PriceUpdaterService
    TOKEN_BATCH_SIZE = 100

    def initialize(client: Client.new)
      @client = client
    end

    def call
      markets = PolymarketMarket
        .where(active: true, closed: false)
        .select(:polymarket_id, :clob_token_ids, :polymarket_event_id, :condition_id)

      return if markets.empty?

      prices   = fetch_prices_for(markets)
      statuses = fetch_statuses_for(markets)
      bulk_update(markets, prices, statuses)
    rescue Polymarket::ApiError => e
      Rails.logger.error("[Polymarket::PriceUpdaterService] API error: #{e.message}")
      raise
    end

    private

    # Normalise whatever the CLOB API returns for a single token into a plain
    # price string. The API can return either a bare string ("0.92") or an
    # object with a "SELL" key ({"SELL" => "0.92"}). Anything else becomes nil.
    def extract_price(raw)
      case raw
      when String then raw
      when Hash   then raw["SELL"]
      end
    end

    def fetch_prices_for(markets)
      all_token_ids = markets.flat_map { |m| m.clob_token_ids || [] }.uniq

      all_token_ids.each_slice(TOKEN_BATCH_SIZE).each_with_object({}) do |batch, prices|
        prices.merge!(@client.post_prices(token_ids: batch))
      end
    end

    # Fetches accepting_orders status for each market from the CLOB API.
    # The CLOB API uses snake_case keys and does not expose a `restricted` field —
    # that is synced separately from the Gamma API via SyncService.
    # Returns a hash keyed by condition_id. Markets without a condition_id are skipped.
    def fetch_statuses_for(markets)
      markets.each_with_object({}) do |market, hash|
        next if market.condition_id.blank?

        data = @client.get_market(market.condition_id)
        hash[market.condition_id] = { accepting_orders: data["accepting_orders"] }
      end
    end

    def bulk_update(markets, prices, statuses)
      now = Time.current

      updates = markets.map do |market|
        tokens = market.clob_token_ids || []
        status = statuses[market.condition_id] || {}
        {
          polymarket_event_id: market.polymarket_event_id,
          polymarket_id:       market.polymarket_id,
          outcome_prices:      tokens.map { |t| extract_price(prices[t]) },
          accepting_orders:    status[:accepting_orders] == true,
          created_at:          now,
          updated_at:          now
        }
      end

      PolymarketMarket.upsert_all(
        updates,
        unique_by: :polymarket_id,
        update_only: %i[outcome_prices accepting_orders]
      )
    end
  end
end
