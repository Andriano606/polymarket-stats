require "rails_helper"

RSpec.describe PolymarketMarket, type: :model do
  let!(:event) do
    PolymarketEvent.create!(
      polymarket_id: "evt-scope-001",
      title: "Scope test event",
      active: true,
      closed: false,
      slug: "scope-test-event"
    )
  end

  def build_market(overrides = {})
    defaults = {
      polymarket_event: event,
      question:         "Test market",
      outcomes:         %w[Yes No],
      outcome_prices:   %w[0.50 0.50],
      active:           true,
      closed:           false,
      accepting_orders: true,
      restricted:       false
    }
    PolymarketMarket.create!(defaults.merge(overrides))
  end

  describe ".tradeable" do
    let!(:tradeable_market) do
      build_market(polymarket_id: "mkt-t-001", slug: "tradeable",
                   active: true, closed: false, accepting_orders: true, restricted: false)
    end
    let!(:frozen_market) do
      build_market(polymarket_id: "mkt-t-002", slug: "frozen",
                   active: true, closed: false, accepting_orders: false, restricted: false)
    end
    # restricted: true is geo-metadata, not filtered server-side — order book is what matters
    let!(:restricted_open_market) do
      build_market(polymarket_id: "mkt-t-003", slug: "restricted-open",
                   active: true, closed: false, accepting_orders: true, restricted: true)
    end
    let!(:closed_market) do
      build_market(polymarket_id: "mkt-t-004", slug: "closed",
                   active: false, closed: true, accepting_orders: true, restricted: false)
    end

    subject(:ids) { described_class.tradeable.pluck(:polymarket_id) }

    it "includes active, non-closed markets with accepting_orders: true" do
      expect(ids).to include(tradeable_market.polymarket_id)
    end

    it "includes markets with restricted: true — geographic flag is not a server-side filter" do
      expect(ids).to include(restricted_open_market.polymarket_id)
    end

    it "excludes markets with accepting_orders: false (frozen order book)" do
      expect(ids).not_to include(frozen_market.polymarket_id)
    end

    it "excludes inactive or closed markets" do
      expect(ids).not_to include(closed_market.polymarket_id)
    end
  end

  describe ".active_markets" do
    let!(:active_frozen) do
      build_market(polymarket_id: "mkt-a-001", slug: "active-frozen",
                   active: true, closed: false, accepting_orders: false, restricted: false)
    end

    it "includes frozen markets (active_markets does not check order book)" do
      expect(described_class.active_markets.pluck(:polymarket_id)).to include(active_frozen.polymarket_id)
    end
  end
end
