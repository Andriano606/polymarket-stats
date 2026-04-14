Rails.application.routes.draw do
  # Job monitoring UI (no authentication required)
  mount MissionControl::Jobs::Engine, at: "/jobs"

  # Swagger/OpenAPI documentation UI and API
  mount Rswag::Ui::Engine,  at: "/api-docs"
  mount Rswag::Api::Engine, at: "/api-docs"

  # BTC Rates API
  namespace :api do
    namespace :v1 do
      resources :btc_rates, only: [] do
        collection do
          get :latest
        end
      end
    end
  end

  # Health check
  get "/up" => "rails/health#show", as: :rails_health_check
end
