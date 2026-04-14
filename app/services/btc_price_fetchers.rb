# BtcPriceFetchers namespace containing all price fetcher implementations.
#
# Single-file structure avoids Zeitwerk autoloading race conditions
# in SolidQueue's concurrent-ruby thread pool workers.
#
# Design patterns:
#   - Template Method (BaseFetcher defines algorithm skeleton)
#   - Value Object (Result uses Data.define for immutability)
#   - Open/Closed (add new sources by subclassing BaseFetcher)
module BtcPriceFetchers
  # Raised when a price fetch attempt fails.
  class FetchError < StandardError; end

  # Immutable value object representing a successfully fetched price.
  Result = Data.define(:rate, :source, :fetched_at)

  # Abstract base fetcher using the Template Method pattern.
  # Subclasses implement #fetch_price_data, #extract_rate, and #source_name.
  class BaseFetcher
    def call
      data = fetch_price_data
      Result.new(
        rate: extract_rate(data),
        source: source_name,
        fetched_at: Time.current
      )
    rescue FetchError
      raise
    rescue StandardError => e
      raise FetchError.new("#{self.class.name} failed: #{e.message}", cause: e)
    end

    private

    def fetch_price_data = raise NotImplementedError, "#{self.class.name} must implement #fetch_price_data"
    def extract_rate(_)  = raise NotImplementedError, "#{self.class.name} must implement #extract_rate"
    def source_name      = raise NotImplementedError, "#{self.class.name} must implement #source_name"
  end

  # Fetches BTC/USD price from CoinGecko's public API (no API key required).
  class CoingeckoFetcher < BaseFetcher
    API_URL = "https://api.coingecko.com/api/v3/simple/price"
    PARAMS  = { ids: "bitcoin", vs_currencies: "usd" }.freeze

    private

    def fetch_price_data
      connection = Faraday.new(url: API_URL) do |f|
        f.request :url_encoded
        f.response :json
        f.adapter Faraday.default_adapter
      end

      response = connection.get("", PARAMS)
      raise FetchError, "CoinGecko responded with HTTP #{response.status}" unless response.success?

      response.body
    end

    def extract_rate(data)
      rate = data.dig("bitcoin", "usd")
      raise FetchError, "Unexpected CoinGecko response: #{data.inspect}" if rate.nil?

      rate
    end

    def source_name = "coingecko"
  end

  # Fetches BTC/USD price from Binance's public API (no API key required).
  class BinanceFetcher < BaseFetcher
    API_URL = "https://api.binance.com/api/v3/ticker/price"
    PARAMS  = { symbol: "BTCUSDT" }.freeze

    private

    def fetch_price_data
      connection = Faraday.new(url: API_URL) do |f|
        f.request :url_encoded
        f.response :json
        f.adapter Faraday.default_adapter
      end

      response = connection.get("", PARAMS)
      raise FetchError, "Binance responded with HTTP #{response.status}" unless response.success?

      response.body
    end

    def extract_rate(data)
      rate = data["price"]
      raise FetchError, "Unexpected Binance response: #{data.inspect}" if rate.nil?

      rate.to_d
    end

    def source_name = "binance"
  end
end
