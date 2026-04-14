module Polymarket
  class PriceUpdaterService
    TOKEN_BATCH_SIZE = 100

    def initialize(client: Client.new)
      @client = client
    end

    def call
      markets = PolymarketMarket
        .where(active: true, closed: false)
        .select(:polymarket_id, :clob_token_ids, :polymarket_event_id)

      return if markets.empty?

      prices = fetch_prices_for(markets)
      bulk_update_prices(markets, prices)
    rescue Polymarket::ApiError => e
      Rails.logger.error("[Polymarket::PriceUpdaterService] API error: #{e.message}")
      raise
    end

    private

    def fetch_prices_for(markets)
      all_token_ids = markets.flat_map { |m| m.clob_token_ids || [] }.uniq

      all_token_ids.each_slice(TOKEN_BATCH_SIZE).each_with_object({}) do |batch, prices|
        prices.merge!(@client.post_prices(token_ids: batch))
      end
    end

    def bulk_update_prices(markets, prices)
      now = Time.current

      updates = markets.map do |market|
        tokens = market.clob_token_ids || []
        {
          polymarket_event_id: market.polymarket_event_id,
          polymarket_id:       market.polymarket_id,
          outcome_prices:      tokens.map { |t| prices[t] },
          created_at:          now,
          updated_at:          now
        }
      end

      PolymarketMarket.upsert_all(
        updates,
        unique_by: :polymarket_id,
        update_only: %i[outcome_prices]
      )
    end
  end
end
