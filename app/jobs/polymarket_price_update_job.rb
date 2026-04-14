class PolymarketPriceUpdateJob < ApplicationJob
  queue_as :polymarket
  limits_concurrency to: 1, key: "polymarket_price_update_singleton", duration: 90.seconds, on_conflict: :discard

  def perform
    Polymarket::PriceUpdaterService.new.call
  end
end
