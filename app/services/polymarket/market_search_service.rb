module Polymarket
  class MarketSearchService
    DEFAULT_SORT  = "liquidity"
    DEFAULT_ORDER = "desc"

    def initialize(params)
      @params = params
    end

    def call
      scope = base_scope
      scope = scope.min_liquidity(@params[:min_liquidity])           if @params[:min_liquidity].present?
      scope = scope.min_volume(@params[:min_volume])                 if @params[:min_volume].present?
      scope = scope.min_probability(@params[:min_probability])       if @params[:min_probability].present?
      scope = scope.max_probability(@params[:max_probability])       if @params[:max_probability].present?
      scope = scope.ends_within_hours(@params[:ends_within_hours])   if @params[:ends_within_hours].present?
      scope = scope.end_before(@params[:end_before])                 if @params[:end_before].present?
      scope.by_sort(
        @params.fetch(:sort_by, DEFAULT_SORT),
        @params.fetch(:sort_order, DEFAULT_ORDER)
      )
    end

    private

    # Default to tradeable markets (accepting_orders: true, not restricted).
    # Pass only_tradeable=false to include all active/non-closed markets regardless
    # of order-book status — useful for monitoring or admin views.
    def base_scope
      if @params[:only_tradeable].to_s == "false"
        PolymarketMarket.includes(:polymarket_event).active_markets
      else
        PolymarketMarket.includes(:polymarket_event).tradeable
      end
    end
  end
end
