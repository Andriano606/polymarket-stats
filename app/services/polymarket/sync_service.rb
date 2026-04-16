module Polymarket
  class SyncService
    LIMIT = 100

    def initialize(client: Client.new)
      @client = client
    end

    def call
      events = fetch_all_events
      return if events.empty?
      sync_events(events)
    rescue Polymarket::ApiError => e
      Rails.logger.error("[Polymarket::SyncService] API error: #{e.message}")
      raise
    end

    private

    def fetch_all_events
      events = []
      offset = 0
      loop do
        batch = @client.get_events(active: true, closed: false, limit: LIMIT, offset: offset)
        events.concat(batch)
        break if batch.size < LIMIT
        offset += LIMIT
      end
      events
    end

    def sync_events(events)
      now = Time.current

      event_records = events.map do |e|
        {
          polymarket_id: e["id"],
          title:         e["title"],
          slug:          e["slug"],
          description:   e["description"],
          active:        e["active"],
          closed:        e["closed"],
          end_date:      e["endDate"],
          raw_data:      e.except("markets"),
          created_at:    now,
          updated_at:    now
        }
      end

      PolymarketEvent.upsert_all(
        event_records.uniq { |r| r[:polymarket_id] },
        unique_by: :polymarket_id,
        update_only: %i[title slug description active closed end_date raw_data]
      )

      event_id_map = PolymarketEvent
        .where(polymarket_id: events.map { |e| e["id"] })
        .pluck(:polymarket_id, :id).to_h

      market_records = events.flat_map do |e|
        db_event_id = event_id_map[e["id"]]
        next [] unless db_event_id

        (e["markets"] || []).map do |m|
          {
            polymarket_event_id: db_event_id,
            polymarket_id:       m["id"],
            question:            m["question"],
            condition_id:        m["conditionId"],
            slug:                m["slug"],
            outcomes:            parse_json_array(m["outcomes"]),
            outcome_prices:      parse_json_array(m["outcomePrices"]),
            clob_token_ids:      parse_json_array(m["clobTokenIds"]),
            liquidity:           m["liquidity"],
            volume:              m["volume"],
            active:            m["active"],
            closed:            m["closed"],
            accepting_orders:  m["acceptingOrders"] == true,
            restricted:        m["restricted"] == true,
            created_at:        now,
            updated_at:        now
          }
        end
      end

      return if market_records.empty?

      PolymarketMarket.upsert_all(
        market_records.uniq { |r| r[:polymarket_id] },
        unique_by: :polymarket_id,
        update_only: %i[polymarket_event_id question condition_id slug outcomes outcome_prices
                        clob_token_ids liquidity volume active closed accepting_orders restricted]
      )
    end

    def parse_json_array(value)
      return value if value.is_a?(Array)
      return [] if value.blank?
      JSON.parse(value)
    rescue JSON::ParserError
      []
    end
  end
end
