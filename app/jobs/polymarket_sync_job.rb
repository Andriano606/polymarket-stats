class PolymarketSyncJob < ApplicationJob
  queue_as :polymarket
  limits_concurrency to: 1, key: "polymarket_sync_singleton", duration: 4.minutes, on_conflict: :discard

  def perform
    Polymarket::SyncService.new.call
  end
end
