Rails.application.routes.draw do
  # Job monitoring UI (no authentication required)
  mount MissionControl::Jobs::Engine, at: "/jobs"

  # Swagger/OpenAPI documentation UI and API
  mount Rswag::Ui::Engine,  at: "/api-docs"
  mount Rswag::Api::Engine, at: "/api-docs"

  namespace :api do
    namespace :v1 do
      # BTC Rates
      resources :btc_rates, only: [] do
        collection do
          get :latest
        end
      end

      # Polymarket Markets
      namespace :polymarket do
        resources :markets, only: [:index]
      end
    end
  end

  # Health check
  get "/up" => "rails/health#show", as: :rails_health_check
end
