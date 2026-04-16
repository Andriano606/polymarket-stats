class AddGinIndexToOutcomePrices < ActiveRecord::Migration[8.1]
  def up
    # GIN index enables efficient JSONB containment queries on outcome_prices.
    # The existing partial functional index on outcome_prices[0] is kept — it
    # still accelerates the common case where the "Yes" token at index 0 is
    # the high-probability outcome.
    execute <<~SQL
      CREATE INDEX index_polymarket_markets_on_outcome_prices_gin
        ON polymarket_markets USING GIN (outcome_prices);
    SQL
  end

  def down
    execute "DROP INDEX IF EXISTS index_polymarket_markets_on_outcome_prices_gin;"
  end
end
