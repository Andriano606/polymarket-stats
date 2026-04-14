class PolymarketMarket < ApplicationRecord
  belongs_to :polymarket_event

  # Default filter: only active, non-closed markets
  scope :active_markets, -> { where(active: true, closed: false) }

  # Liquidity / volume thresholds
  scope :min_liquidity, ->(val) { where("liquidity >= ?", val) }
  scope :min_volume,    ->(val) { where("volume >= ?", val) }

  # Probability filters via the first outcome price (the "Yes" price).
  # Only applies to rows where outcome_prices[0] is a plain string (not an object or null).
  # Two chained where clauses avoid confusion with the `?` regex quantifier.
  PRICE_IS_STRING = "jsonb_typeof(outcome_prices->0) = 'string'"
  PRICE_CAST      = "CAST(outcome_prices->>0 AS decimal)"

  scope :min_probability, ->(val) { where(PRICE_IS_STRING).where("#{PRICE_CAST} >= ?", val) }
  scope :max_probability, ->(val) { where(PRICE_IS_STRING).where("#{PRICE_CAST} <= ?", val) }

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
