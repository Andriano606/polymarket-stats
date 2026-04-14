# polymarket-stats

Rails 8.1.3 API-only application that tracks real-time BTC/USD exchange rates.
Stores rates every 5 seconds via a recurring SolidQueue job.

## Tech Stack

| Component         | Gem / Tool                 | Notes                                   |
| ----------------- | -------------------------- | --------------------------------------- |
| Framework         | Rails 8.1.3 (API-only)     |                                         |
| Language          | Ruby 3.4.8                 |                                         |
| Database          | PostgreSQL 17 (Docker)     | port 5434                               |
| Background jobs   | solid_queue 1.4.0          | DB-backed, Puma plugin in development   |
| Cache store       | solid_cache 1.0.10         | DB-backed                               |
| Job monitoring UI | mission_control-jobs 1.1.0 | Mounted at /jobs, no auth               |
| API documentation | rswag-api + rswag-ui       | Swagger UI at /api-docs                 |
| HTTP client       | Faraday                    | BTC price fetching                      |
| Asset pipeline    | Propshaft                  | Required for Mission Control / Rswag UI |
| Tests             | rspec-rails + rswag-specs  |                                         |

## Architecture

### Key Design Decisions

**Single-file service namespace** (`app/services/btc_price_fetchers.rb`) — all fetcher classes
live in one file to avoid Zeitwerk autoload race conditions in SolidQueue's concurrent-ruby
thread pool workers. The namespace and class hierarchy are preserved; only the file structure
is flattened.

**recurring.yml scheduling** — `FetchBtcRateJob` is scheduled via `config/recurring.yml`
with `schedule: every 5 seconds`. SolidQueue's dispatcher (polling_interval: 1s) dispatches
the job on time. No self-scheduling required.

**Single PostgreSQL database** — primary, queue, and cache all use the same physical DB
(`polymarket_stats_development`). Each has its own `migrations_paths` for schema isolation.

### Folder Structure

```
app/
  controllers/api/v1/
    btc_rates_controller.rb      # GET /api/v1/btc_rates/latest
  jobs/
    fetch_btc_rate_job.rb        # Recurring every 5s, limits_concurrency guard
  models/
    btc_rate.rb                  # AR model, latest scope, validations
  services/
    btc_price_fetchers.rb        # All fetcher classes in one file (namespace + subclasses)
    store_btc_rate_service.rb    # Orchestrates fetch + persist (DI pattern)

config/
  recurring.yml                  # fetch_btc_rate: every 5 seconds
  queue.yml                      # SolidQueue workers/dispatchers
  cache.yml                      # SolidCache config
  database.yml                   # Single-DB setup (port 5434)
  initializers/
    mission_control.rb           # No auth, ActionController::Base override
    rswag_api.rb / rswag_ui.rb   # Swagger config

swagger/v1/swagger.yaml          # Generated — do not edit manually
spec/swagger_helper.rb           # OpenAPI 3.0.1 spec definition
spec/requests/api/v1/
  btc_rates_spec.rb              # Rswag request spec
```

### Design Patterns

| Pattern           | Location                                                     |
| ----------------- | ------------------------------------------------------------ |
| Template Method   | `BtcPriceFetchers::BaseFetcher` → subclasses                 |
| Dependency Inject | `StoreBtcRateService#initialize(fetcher:)`                   |
| Value Object      | `BtcPriceFetchers::Result` (Ruby `Data.define`)              |
| Concurrency Guard | `FetchBtcRateJob` `limits_concurrency on_conflict: :discard` |

## Running Locally

```bash
# 1. Start PostgreSQL (port 5434)
docker compose up -d

# 2. Create databases + run migrations + load solid schemas
bin/rails db:prepare
bin/rails db:schema:load:queue db:schema:load:cache

# 3. Start server (Puma + SolidQueue auto-start in development)
bin/rails server
```

The recurring task `fetch_btc_rate` fires automatically every 5 seconds once the server starts.
No manual job bootstrap is needed.

## API Endpoints

| Method | Path                       | Description                    | Auth |
| ------ | -------------------------- | ------------------------------ | ---- |
| GET    | `/api/v1/btc_rates/latest` | Most recent BTC/USD rate       | None |
| GET    | `/api-docs`                | Swagger UI                     | None |
| GET    | `/jobs`                    | Mission Control job monitoring | None |
| GET    | `/up`                      | Health check                   | None |

## Generating Swagger Docs

```bash
RAILS_ENV=test bin/rails rswag:specs:swaggerize
```

## Adding a New Price Source

1. Add a new class inside `app/services/btc_price_fetchers.rb` extending `BaseFetcher`
2. Implement `fetch_price_data`, `extract_rate(data)`, and `source_name`
3. Inject it: `StoreBtcRateService.new(fetcher: BtcPriceFetchers::MyFetcher.new).call`

## Notes

- **CoinGecko free API** rate-limits at ~10–30 req/min; some fetches may return nil when throttled.
  For production, consider caching the last successful value or using an API with higher limits.
- **Port 5434** used for PostgreSQL (5432 and 5433 are occupied by other local services).
- **Mission Control** requires `base_controller_class = "ActionController::Base"` in API-only apps.
- **Schema loading**: `db:prepare` handles the primary schema; queue/cache schemas need an extra
  `bin/rails db:schema:load:queue db:schema:load:cache` step (included in `bin/setup`).
