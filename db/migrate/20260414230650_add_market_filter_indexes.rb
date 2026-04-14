class AddMarketFilterIndexes < ActiveRecord::Migration[8.1]
  def up
    add_index :polymarket_markets, :liquidity
    add_index :polymarket_markets, :volume
    add_index :polymarket_markets, [:active, :closed]

    # Partial functional index on first outcome price for fast probability filtering.
    # Only covers rows where outcome_prices[0] is a plain decimal string (e.g. "0.96"),
    # skipping rows that store objects like [{"SELL":"0.86"}] or empty arrays.
    execute <<~SQL
      CREATE INDEX index_polymarket_markets_on_first_price
        ON polymarket_markets (( CAST(outcome_prices->>0 AS decimal) ))
        WHERE jsonb_typeof(outcome_prices->0) = 'string'
          AND outcome_prices->>0 ~ '^[0-9]*\\.?[0-9]+$';
    SQL
  end

  def down
    remove_index :polymarket_markets, :liquidity
    remove_index :polymarket_markets, :volume
    remove_index :polymarket_markets, [:active, :closed]
    execute "DROP INDEX IF EXISTS index_polymarket_markets_on_first_price;"
  end
end
