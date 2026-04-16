# Low-level Faraday wrapper for both Polymarket APIs.
#
# Usage:
#   client = Polymarket::Client.new
#   client.get_events(active: true, closed: false)
#   client.post_prices(token_ids: ["0xabc...", "0xdef..."])
module Polymarket
  class Client
    GAMMA_URL = "https://gamma-api.polymarket.com"
    CLOB_URL  = "https://clob.polymarket.com"

    # Fetches a page of events from the Gamma API.
    #
    # @param active  [Boolean] filter by active flag
    # @param closed  [Boolean] filter by closed flag
    # @param limit   [Integer] page size (max 100)
    # @param offset  [Integer] pagination offset
    # @return [Array<Hash>] parsed event objects
    def get_events(active: true, closed: false, limit: 100, offset: 0)
      params = { active: active, closed: closed, limit: limit, offset: offset }
      get(gamma_conn, "/events", params)
    end

    # Fetches midpoint prices for a batch of token IDs from the CLOB API.
    #
    # @param token_ids [Array<String>] list of token IDs (max ~100 at a time)
    # @return [Hash] token_id => midpoint price string
    def post_prices(token_ids:)
      body = token_ids.map { |id| { token_id: id } }
      post_json(clob_conn, "/prices", body)
    end

    # Fetches a single market's metadata from the CLOB API, including
    # acceptingOrders and restricted status.
    #
    # @param condition_id [String]
    # @return [Hash] market object, or {} if the request fails
    def get_market(condition_id)
      get(clob_conn, "/markets/#{condition_id}")
    rescue Polymarket::ApiError
      {}
    end

    private

    def gamma_conn
      @gamma_conn ||= build_conn(GAMMA_URL)
    end

    def clob_conn
      @clob_conn ||= build_conn(CLOB_URL)
    end

    def build_conn(base_url)
      Faraday.new(url: base_url) do |f|
        f.request  :url_encoded
        f.response :json
        f.adapter  Faraday.default_adapter
      end
    end

    def get(conn, path, params = {})
      response = conn.get(path, params)
      raise ApiError, "GET #{path} returned HTTP #{response.status}" unless response.success?

      response.body
    end

    def post_json(conn, path, body)
      conn_json = Faraday.new(url: conn.url_prefix.to_s) do |f|
        f.request  :json
        f.response :json
        f.adapter  Faraday.default_adapter
      end

      response = conn_json.post(path, body)
      raise ApiError, "POST #{path} returned HTTP #{response.status}" unless response.success?

      response.body
    end
  end
end
