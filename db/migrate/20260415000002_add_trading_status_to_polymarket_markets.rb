class AddTradingStatusToPolymarketMarkets < ActiveRecord::Migration[8.1]
  def change
    add_column :polymarket_markets, :accepting_orders, :boolean, default: false, null: false
    add_column :polymarket_markets, :restricted,       :boolean, default: false, null: false

    # Composite index covers the four equality conditions in the .tradeable scope,
    # replacing the existing [:active, :closed] index for those queries.
    add_index :polymarket_markets, [:active, :closed, :accepting_orders, :restricted],
              name: "index_polymarket_markets_on_trading_status"
  end
end
