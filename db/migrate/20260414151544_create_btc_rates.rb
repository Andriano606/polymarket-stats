class CreateBtcRates < ActiveRecord::Migration[8.1]
  def change
    create_table :btc_rates do |t|
      t.decimal  :rate,       precision: 18, scale: 8, null: false
      t.datetime :fetched_at, null: false
      t.string   :source,     null: false, default: "coingecko"

      t.timestamps
    end

    add_index :btc_rates, :fetched_at
    add_index :btc_rates, [ :fetched_at, :source ]
  end
end
