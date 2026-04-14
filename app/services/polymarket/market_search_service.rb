module Polymarket
  class MarketSearchService
    DEFAULT_SORT  = "liquidity"
    DEFAULT_ORDER = "desc"

    def initialize(params)
      @params = params
    end

    def call
      scope = PolymarketMarket.includes(:polymarket_event).active_markets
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
  end
end
