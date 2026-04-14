# Orchestrates fetching a BTC price and persisting it to the database.
#
# Follows Single Responsibility (fetch and store are separate concerns) and
# Dependency Inversion (accepts any fetcher conforming to BaseFetcher interface).
#
# Usage:
#   StoreBtcRateService.new.call                                    # default CoinGecko
#   StoreBtcRateService.new(fetcher: BtcPriceFetchers::BinanceFetcher.new).call
class StoreBtcRateService
  def initialize(fetcher: ::BtcPriceFetchers::CoingeckoFetcher.new)
    @fetcher = fetcher
  end

  # Fetches the current BTC/USD rate and stores it.
  # @return [BtcRate, nil] the persisted record, or nil on fetch failure
  def call
    result = @fetcher.call
    BtcRate.create!(
      rate: result.rate,
      source: result.source,
      fetched_at: result.fetched_at
    )
  rescue BtcPriceFetchers::FetchError => e
    Rails.logger.error("[StoreBtcRateService] Fetch failed: #{e.message}")
    nil
  end
end
