# GET /api/v1/polymarket/markets

Returns a paginated list of **active, non-closed** Polymarket markets.  
Use the filter parameters to surface "safe bet" opportunities — markets where **any** outcome (Yes, No, or a categorical option) has a probability near certainty combined with strong liquidity.

---

## Base URL

```
GET http://localhost:3000/api/v1/polymarket/markets
```

---

## Query Parameters

### Pagination

| Parameter | Type    | Default | Max | Description                  |
|-----------|---------|---------|-----|------------------------------|
| `page`    | integer | `1`     | —   | Page number to retrieve      |
| `limit`   | integer | `25`    | `100` | Number of markets per page |

---

### Probability

Filters on **any element** of the `outcome_prices` array on a **0–1 scale** (e.g. `0.96` = 96%). A market matches if **at least one** of its outcomes satisfies the threshold — the triggering outcome may be at any index (Yes, No, or any categorical option).

> Only outcomes stored as plain decimal strings are evaluated. Prices stored as objects (e.g. `{"SELL": "0.86"}`) are automatically skipped during filtering.

| Parameter         | Type  | Description                                                        | Example |
|-------------------|-------|--------------------------------------------------------------------|---------|
| `min_probability` | float | Return markets where **any** outcome probability is **≥ this value** | `0.90` |
| `max_probability` | float | Return markets where **any** outcome probability is **≤ this value** | `0.99` |

**Common patterns:**

```
# Any outcome at 90–99% certainty (catches both high-Yes and high-No safe bets)
min_probability=0.90&max_probability=0.99

# At least one outcome is highly uncertain (spread markets)
max_probability=0.60

# Tight certainty band on any outcome
min_probability=0.95&max_probability=0.97
```

**Identifying which outcome triggered the match:**  
The full `outcomes` and `outcome_prices` arrays are always returned in the response. Zip them together to find the high-probability outcome:

```js
market.outcomes.forEach((label, i) => {
  if (parseFloat(market.outcome_prices[i]) >= 0.90) {
    console.log(`Safe bet: "${label}" at ${market.outcome_prices[i]}`);
  }
});
```

---

### Liquidity & Volume

| Parameter      | Type  | Description                                      | Example   |
|----------------|-------|--------------------------------------------------|-----------|
| `min_liquidity` | float | Minimum total liquidity in USDC                 | `1000.0`  |
| `min_volume`    | float | Minimum total traded volume in USDC              | `5000.0`  |

Higher liquidity and volume indicate a more active market with tighter spreads and greater certainty in the quoted price.

---

### Time to Maturity

Both parameters filter on the **parent event's `end_date`**. They can be used independently or together.

| Parameter          | Type            | Description                                                       | Example                    |
|--------------------|-----------------|-------------------------------------------------------------------|----------------------------|
| `ends_within_hours` | float          | Return markets whose event ends **within the next N hours**       | `48`                       |
| `end_before`        | ISO 8601 datetime | Return markets whose event ends **before this timestamp**       | `2025-12-31T23:59:59Z`     |

> If both parameters are provided, both conditions apply (AND logic). This can be used to build a time window: e.g. events ending in the next 24–48 hours only.

---

### Sorting

| Parameter    | Type   | Default      | Allowed values                    |
|--------------|--------|--------------|-----------------------------------|
| `sort_by`    | string | `liquidity`  | `liquidity`, `volume`, `end_date` |
| `sort_order` | string | `desc`       | `asc`, `desc`                     |

`NULL` values always sort last regardless of direction.

---

## Response Format

```json
{
  "data": [
    {
      "id": "0xdef456",
      "question": "Will BTC exceed $100k in 2025?",
      "slug": "btc-100k-2025-market",
      "condition_id": "0xabc...",
      "outcomes": ["Yes", "No"],
      "outcome_prices": ["0.96", "0.04"],
      "liquidity": "15234.50",
      "volume": "98450.00",
      "active": true,
      "closed": false,
      "event": {
        "id": "0xabc123",
        "title": "Will BTC exceed $100k in 2025?",
        "description": "Resolves YES if BTC closes above $100,000 on any day in 2025.",
        "end_date": "2025-12-31T23:59:59Z",
        "slug": "btc-100k-2025"
      }
    },
    {
      "id": "0xghi789",
      "question": "Will BTC exceed $200k in 2025?",
      "slug": "btc-200k-2025-market",
      "condition_id": "0xdef...",
      "outcomes": ["Yes", "No"],
      "outcome_prices": ["0.04", "0.96"],
      "liquidity": "8200.00",
      "volume": "31000.00",
      "active": true,
      "closed": false,
      "event": {
        "id": "0xabc123",
        "title": "Will BTC exceed $200k in 2025?",
        "description": "Resolves YES if BTC closes above $200,000 on any day in 2025.",
        "end_date": "2025-12-31T23:59:59Z",
        "slug": "btc-200k-2025"
      }
    }
  ],
  "meta": {
    "total": 342,
    "page": 1,
    "limit": 25,
    "pages": 14,
    "next": 2,
    "prev": null
  }
}
```

### `data[]` fields

| Field            | Type            | Description                                                                 |
|------------------|-----------------|-----------------------------------------------------------------------------|
| `id`             | string          | Polymarket market ID                                                        |
| `question`       | string          | Market question text                                                        |
| `slug`           | string / null   | URL-friendly identifier                                                     |
| `condition_id`   | string / null   | On-chain condition ID                                                       |
| `outcomes`       | string[]        | Outcome labels, e.g. `["Yes", "No"]`                                       |
| `outcome_prices` | array           | Probability per outcome (0–1), parallel to `outcomes`. May be strings or objects. Use both arrays together to identify which outcome is the safe bet. |
| `liquidity`      | string / null   | Total liquidity in USDC (decimal string to avoid float precision loss)      |
| `volume`         | string / null   | Total traded volume in USDC (decimal string)                                |
| `active`         | boolean         | Always `true` (inactive markets are excluded by default)                   |
| `closed`         | boolean         | Always `false` (closed markets are excluded by default)                    |
| `event`          | object          | Parent event summary (see below)                                            |

### `event` fields

| Field         | Type            | Description                        |
|---------------|-----------------|------------------------------------|
| `id`          | string          | Polymarket event ID                |
| `title`       | string          | Event title                        |
| `description` | string / null   | Full resolution description        |
| `end_date`    | ISO 8601 / null | When the event resolves            |
| `slug`        | string / null   | URL-friendly identifier            |

### `meta` fields

| Field   | Type          | Description                          |
|---------|---------------|--------------------------------------|
| `total` | integer       | Total records matching all filters   |
| `page`  | integer       | Current page number                  |
| `limit` | integer       | Items per page                       |
| `pages` | integer       | Total number of pages                |
| `next`  | integer / null | Next page number, `null` on last page |
| `prev`  | integer / null | Previous page number, `null` on first page |

---

## Example Requests

### Safe bets: high probability + high liquidity, resolving soon

```bash
curl "http://localhost:3000/api/v1/polymarket/markets?\
min_probability=0.90&\
max_probability=0.99&\
min_liquidity=10000&\
ends_within_hours=48&\
sort_by=liquidity&\
sort_order=desc"
```

### Safe bets on any outcome (including "No") with volume

```bash
curl "http://localhost:3000/api/v1/polymarket/markets?\
min_probability=0.96&\
min_volume=5000&\
sort_by=volume&\
sort_order=desc"
```

### Markets expiring before end of year, second page

```bash
curl "http://localhost:3000/api/v1/polymarket/markets?\
end_before=2025-12-31T23%3A59%3A59Z&\
sort_by=end_date&\
sort_order=asc&\
page=2&\
limit=50"
```

### All active markets sorted by volume (no filters)

```bash
curl "http://localhost:3000/api/v1/polymarket/markets?sort_by=volume&sort_order=desc"
```

---

## Swagger UI

Interactive documentation is available at:

```
http://localhost:3000/api-docs
```
