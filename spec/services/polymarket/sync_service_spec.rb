require "rails_helper"

RSpec.describe Polymarket::SyncService, type: :model do
  let(:client) { instance_double(Polymarket::Client) }
  subject(:service) { described_class.new(client: client) }

  # Minimal well-formed API response with the new trading-status fields
  let(:market_payload) do
    {
      "id"              => "mkt-sync-001",
      "question"        => "Will X happen?",
      "conditionId"     => "0xcond001",
      "slug"            => "will-x-happen",
      "outcomes"        => '["Yes","No"]',
      "outcomePrices"   => '["0.60","0.40"]',
      "clobTokenIds"    => '["tok1","tok2"]',
      "liquidity"       => "5000",
      "volume"          => "12000",
      "active"          => true,
      "closed"          => false,
      "acceptingOrders" => true,
      "restricted"      => false
    }
  end

  let(:event_payload) do
    {
      "id"          => "evt-sync-001",
      "title"       => "Sync test event",
      "slug"        => "sync-test-event",
      "description" => nil,
      "active"      => true,
      "closed"      => false,
      "endDate"     => nil,
      "markets"     => [market_payload]
    }
  end

  before do
    allow(client).to receive(:get_events).and_return([event_payload])
  end

  describe "#call" do
    it "persists accepting_orders from the API response" do
      service.call
      market = PolymarketMarket.find_by(polymarket_id: "mkt-sync-001")
      expect(market.accepting_orders).to be(true)
    end

    it "persists restricted from the API response" do
      service.call
      market = PolymarketMarket.find_by(polymarket_id: "mkt-sync-001")
      expect(market.restricted).to be(false)
    end

    it "updates accepting_orders on re-sync when the value changes" do
      service.call

      # Simulate API returning acceptingOrders: false on next sync
      updated_payload = market_payload.merge("acceptingOrders" => false)
      allow(client).to receive(:get_events)
        .and_return([event_payload.merge("markets" => [updated_payload])])

      service.call

      market = PolymarketMarket.find_by(polymarket_id: "mkt-sync-001")
      expect(market.accepting_orders).to be(false)
    end

    it "persists restricted: true when the API returns it" do
      restricted_payload = market_payload.merge(
        "id"         => "mkt-sync-002",
        "slug"       => "restricted-market",
        "restricted" => true
      )
      allow(client).to receive(:get_events)
        .and_return([event_payload.merge("markets" => [restricted_payload])])

      service.call

      market = PolymarketMarket.find_by(polymarket_id: "mkt-sync-002")
      expect(market.restricted).to be(true)
    end
  end
end
