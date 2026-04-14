class CreatePolymarketTables < ActiveRecord::Migration[8.1]
  def change
    create_table :polymarket_events do |t|
      t.string   :polymarket_id, null: false
      t.string   :title
      t.string   :slug
      t.text     :description
      t.boolean  :active,   default: false
      t.boolean  :closed,   default: false
      t.datetime :end_date
      t.jsonb    :raw_data, default: {}
      t.timestamps
    end
    add_index :polymarket_events, :polymarket_id, unique: true

    create_table :polymarket_markets do |t|
      t.references :polymarket_event, null: false, foreign_key: true
      t.string   :polymarket_id, null: false
      t.string   :question
      t.string   :condition_id
      t.string   :slug
      t.jsonb    :outcomes,       default: []
      t.jsonb    :outcome_prices, default: []
      t.jsonb    :clob_token_ids, default: []
      t.decimal  :liquidity, precision: 20, scale: 2
      t.decimal  :volume,    precision: 20, scale: 2
      t.boolean  :active,  default: false
      t.boolean  :closed,  default: false
      t.timestamps
    end
    add_index :polymarket_markets, :polymarket_id, unique: true
  end
end
