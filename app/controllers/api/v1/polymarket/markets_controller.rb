module Api
  module V1
    module Polymarket
      class MarketsController < ApplicationController
        # GET /api/v1/polymarket/markets
        def index
          scope           = ::Polymarket::MarketSearchService.new(filter_params).call
          pagy_instance, markets = pagy(scope)

          render json: {
            data: markets.map { |m| serialize_market(m) },
            meta: {
              total:  pagy_instance.count,
              page:   pagy_instance.page,
              limit:  pagy_instance.limit,
              pages:  pagy_instance.pages,
              next:   pagy_instance.next,
              prev:   pagy_instance.previous
            }
          }, status: :ok
        end

        private

        def filter_params
          params.permit(
            :min_liquidity,
            :min_volume,
            :min_probability,
            :max_probability,
            :ends_within_hours,
            :end_before,
            :only_tradeable,
            :sort_by,
            :sort_order,
            :page,
            :limit
          )
        end

        def serialize_market(market)
          event = market.polymarket_event
          {
            id:             market.polymarket_id,
            question:       market.question,
            slug:           market.slug,
            condition_id:   market.condition_id,
            outcomes:       market.outcomes,
            outcome_prices: market.outcome_prices,
            liquidity:      market.liquidity&.to_s,
            volume:         market.volume&.to_s,
            active:           market.active,
            closed:           market.closed,
            accepting_orders: market.accepting_orders,
            restricted:       market.restricted,
            event: {
              id:          event.polymarket_id,
              title:       event.title,
              description: event.description,
              end_date:    event.end_date&.iso8601,
              slug:        event.slug
            }
          }
        end
      end
    end
  end
end
