class PolymarketEvent < ApplicationRecord
  has_many :polymarket_markets, dependent: :destroy
end
