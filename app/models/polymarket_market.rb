class PolymarketMarket < ApplicationRecord
  belongs_to :polymarket_event

  # Default filter: only active, non-closed markets
  scope :active_markets, -> { where(active: true, closed: false) }

  # Tradeable: active, non-closed, order book open.
  # `restricted` is geographic metadata from the Gamma API (reflects the caller's IP region,
  # not a global market property) so it is excluded from this server-side filter.
  # The frontend can use the `restricted` field in the response for client-side display.
  scope :tradeable, -> { where(active: true, closed: false, accepting_orders: true) }

  # Liquidity / volume thresholds
  scope :min_liquidity, ->(val) { where("liquidity >= ?", val) }
  scope :min_volume,    ->(val) { where("volume >= ?", val) }

  # Universal probability scopes — check ANY element in the outcome_prices array,
  # not just the first ("Yes") token. This surfaces safe bets on "No" outcomes or
  # any categorical option.
  #
  # Handles two storage formats produced by the sync/price-updater pipeline:
  #   Plain string:  ["0.92", "0.08"]           (from Gamma API initial sync)
  #   SELL object:   [{"SELL":"0.92"}, ...]     (from CLOB price updater)
  #
  # A LATERAL subquery extracts the scalar price string from either format,
  # then the outer WHERE applies the regex guard and decimal comparison.
  # Regex uses [.] not \. so ActiveRecord doesn't treat ? as a bind placeholder.
  PRICE_EXTRACT_SQL = <<~SQL.squish
    EXISTS (
      SELECT 1
      FROM jsonb_array_elements(outcome_prices) AS raw(elem),
           LATERAL (
             SELECT CASE
               WHEN jsonb_typeof(raw.elem) = 'string' THEN raw.elem #>> '{}'
               ELSE raw.elem ->> 'SELL'
             END AS price
           ) AS parsed
      WHERE parsed.price ~ '^[0-9]*[.][0-9]+$|^[0-9]+$'
  SQL

  EXISTS_ABOVE = ->(val) { ["#{PRICE_EXTRACT_SQL} AND CAST(parsed.price AS decimal) >= ?)", val] }
  EXISTS_BELOW = ->(val) { ["#{PRICE_EXTRACT_SQL} AND CAST(parsed.price AS decimal) <= ?)", val] }

  scope :with_probability_above, ->(val) { where(*EXISTS_ABOVE.call(val)) }
  scope :with_probability_below, ->(val) { where(*EXISTS_BELOW.call(val)) }

  # Aliases — preserve the existing API surface used by MarketSearchService and callers.
  scope :min_probability, ->(val) { with_probability_above(val) }
  scope :max_probability, ->(val) { with_probability_below(val) }

  # Time-to-maturity filters — require joining the parent event
  scope :ends_within_hours, ->(n) {
    joins(:polymarket_event).where("polymarket_events.end_date <= ?", Time.current + n.to_f.hours)
  }
  scope :end_before, ->(dt) {
    joins(:polymarket_event).where("polymarket_events.end_date <= ?", dt)
  }

  # Sorting — end_date lives on the event, so a join is needed when sorting by it
  SORT_COLUMNS = {
    "liquidity" => "polymarket_markets.liquidity",
    "volume"    => "polymarket_markets.volume",
    "end_date"  => "polymarket_events.end_date"
  }.freeze

  scope :by_sort, ->(field, direction) {
    col = SORT_COLUMNS.fetch(field.to_s, "polymarket_markets.liquidity")
    dir = direction.to_s.downcase == "asc" ? "ASC" : "DESC"

    if col == "polymarket_events.end_date"
      joins(:polymarket_event).order("#{col} #{dir} NULLS LAST")
    else
      order("#{col} #{dir} NULLS LAST")
    end
  }
end
