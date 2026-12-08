# Backend plan: Java Spring Boot

A plan for a server behind the Flutter app. Today the app is self-contained:
a mock feed generates prices on the device, and the wallet, holdings, orders
and watchlists live in `shared_preferences`. This plan moves prices, order
execution and saved data to a Spring Boot service, without changing the app's
screens or its domain rules.

Status: **plan only**. Nothing here is built yet.

## 1. Goals and non-goals

**Goals**
- One source of truth for prices, shared by every client.
- Orders filled on the server, atomically, at the server's live price.
- Watchlists, portfolio, order history and profile kept per user, on any device.
- The same rules the app enforces today, so no behaviour changes for the user.
- Money stays exact: integer paise, never floating point.

**Non-goals (for now)**
- Real exchange connectivity, real money, KYC or payments.
- Limit, stop or after-market orders. Market orders only, as in the app.
- Short selling, margin, F&O.

## 2. Stack

| Concern | Choice | Why |
|---|---|---|
| Language / runtime | **Java 25 (LTS)** | Records, sealed types and pattern matching mirror the app's Dart domain model. |
| Framework | **Spring Boot 4.x** (3.5.x works too if the team is on it) | Standard, well supported. |
| HTTP | Spring Web MVC on **virtual threads** | Simple blocking code that still scales. |
| Live prices | **Spring WebSocket**, plain JSON frames | Flutter's `web_socket_channel` speaks it directly; no STOMP client needed. |
| Database | **PostgreSQL 17** | Row locks and transactions for order execution. |
| Data access | Spring Data JPA (Hibernate), plain SQL where locking matters | |
| Migrations | **Flyway** | Versioned schema, like the app's versioned JSON. |
| Auth | Spring Security, **JWT** access tokens + rotating refresh tokens | Stateless API, works the same on mobile and web. |
| Validation | Jakarta Bean Validation + domain checks | |
| API docs | springdoc-openapi (OpenAPI 3.1, Swagger UI in dev) | The contract the Flutter client is built against. |
| Errors | RFC 9457 **Problem Details** | One error shape, mapped to the app's `Failure` types. |
| Build | Gradle (Kotlin DSL) | |
| Tests | JUnit 5, AssertJ, **Testcontainers** (real Postgres), Spring Boot test slices | |
| Ops | Actuator, Micrometer + Prometheus, structured JSON logs | |
| Local run | Docker Compose: app + Postgres | `docker compose up` is the whole setup. |

## 3. Architecture

The server mirrors the app's Clean Architecture, feature by feature. Each
module has a pure-Java **domain** (no Spring), an **application** layer (use
cases, transactions) and **adapters** (REST, WebSocket, persistence).
Spring Modulith can check that modules only talk through their public API.

```
com.example.trading
├── market/        # stock universe, price simulator, quote cache, WebSocket feed
├── account/       # users, auth, profile, preferences
├── watchlist/     # watchlists and their ordered symbols
├── portfolio/     # wallet, holdings, order execution, order history
├── holdings/      # valuation and summary (read side)
└── shared/        # Money, Percent, ids, errors, clock, security config
```

```mermaid
flowchart LR
    App[Flutter app] -- "REST /api/v1 (JWT)" --> API[Controllers]
    App -- "WebSocket /ws/quotes" --> WS[Quote socket handler]
    API --> UC[Use cases]
    UC --> D[Domain: Portfolio.execute, OrderValidator, WatchlistRules]
    UC --> DB[(PostgreSQL)]
    SIM[Price simulator] --> QC[Quote cache<br/>latest quote per symbol]
    QC --> WS
    QC -- "LTP at fill time" --> UC
```

### Money and numbers
- `Money` is a Java record around a `long` number of **paise**. Columns are `BIGINT`. JSON fields end in `Paise` (`"lastPricePaise": 294535`).
- `Percent` is a `long` number of **basis points** (`"changeBp": 42` = 0.42 %).
- Division (average price, percentages) rounds **half-up once**, at the end, as in the app.
- No `double` and no `BigDecimal` arithmetic on money. The client formats; the server never sends formatted strings.

## 4. Market data

### 4.1 Simulator
The app's `MockMarketFeedDataSource` moves to the server, with the same model:
- Ten stocks, seeded with the app's previous closes (RELIANCE 2,945.35 … AXISBANK).
- Random walk drifting back towards the opening price, snapped to the **₹0.05 tick**, capped at **±20 %** of previous close.
- Rate `ticksPerSecondPerStock`, default 2, allowed 0.5 to 20. One scheduler thread emits bursty ticks to random stocks.
- `MarketDataSource` is an interface: `SimulatedMarketDataSource` today, and a real vendor adapter could replace it later without touching the rest.

### 4.2 Quote cache
- `QuoteCache` holds the latest `Quote` per symbol in a `ConcurrentHashMap` (symbol, LTP, previous close, sequence, timestamp).
- **Order execution reads its price from here**, never from the client.
- A daily job at market open writes yesterday's last price as the new **previous close** (`daily_close` table), so day change and day's P&L reset each day.
- A single instance is enough for this app. To run several instances, publish ticks through Redis pub/sub (or Postgres `LISTEN/NOTIFY`) so all of them share one simulator.

### 4.3 WebSocket protocol
Endpoint `wss://host/ws/quotes?token=<access JWT>`. JSON text frames.

Client → server
```json
{ "type": "subscribe",   "symbols": ["RELIANCE", "INFY"] }
{ "type": "unsubscribe", "symbols": ["INFY"] }
{ "type": "subscribe",   "symbols": ["*"] }
```

Server → client
```json
{ "type": "snapshot", "quotes": [ { "symbol": "RELIANCE", "lastPricePaise": 294535,
  "previousClosePaise": 294535, "sequence": 0, "ts": "2026-12-08T09:15:00Z" } ] }
{ "type": "ticks", "quotes": [ { "symbol": "INFY", "lastPricePaise": 154000,
  "previousClosePaise": 153270, "sequence": 8812, "ts": "..." } ] }
{ "type": "status", "feed": "live" | "paused", "ticksPerSecondPerStock": 2 }
{ "type": "error", "code": "UNKNOWN_SYMBOL", "detail": "..." }
```

- On subscribe the server sends a **snapshot** first, so a screen never waits for the first tick.
- Ticks are **coalesced per connection**: every 100 ms the server sends the latest quote of each symbol that changed. At 200 ticks/s a client gets at most 10 frames/s. This matches the app's once-per-frame flush.
- `sequence` lets the client drop stale or duplicate quotes after a reconnect.
- Heartbeat every 15 s. The client reconnects with backoff and resubscribes.
- Slow clients: if a send buffer passes a limit the server drops that client's oldest pending batch, never blocking the simulator.

### 4.4 Feed controls
The app's Profile › Market feed (tick rate, pause) controls the **shared** simulator, so on the server it becomes an **admin-only** API (`ROLE_ADMIN`, or only enabled in the `dev` profile). Normal users see the status card read-only. The performance overlay stays a client-only setting.

## 5. Domain rules carried over from the app

| Rule | Server behaviour |
|---|---|
| Starting wallet | ₹10,00,000.00 on sign-up (`100000000` paise). |
| Quantity | Whole number 1 to 1,00,000 per order. |
| Buy | `quantity × LTP ≤ balance`, else `INSUFFICIENT_FUNDS` with the shortfall in paise. |
| Sell | `quantity ≤ held`, else `INSUFFICIENT_HOLDINGS` (or `NOT_HELD`). |
| Average price | Derived as `invested ÷ quantity`, rounded once; never stored. |
| Sell cost | Invested reduced **in proportion** to shares sold; realised P&L exact. A holding sold to 0 is removed. |
| Watchlists | At most 10 per user; name 1–30 characters, trimmed, unique case-insensitively; no duplicate symbols in a list. |
| Profile | Display name 1–30 characters; initials up to 2, derived from the name if empty; avatar colour 0–4. |
| Order history | All orders kept in the database; the API pages them, newest first. |

The domain classes are a direct Java port of the Dart ones (`Portfolio.execute`,
`OrderValidator`, `WatchlistRules`, `BuildHoldingsView`), and the port is
tested with the **same test cases** as the app (see §10).

## 6. Order execution

```mermaid
sequenceDiagram
    actor User
    participant App as Flutter app
    participant API as POST /orders
    participant UC as PlaceMarketOrder
    participant QC as QuoteCache
    participant DB as PostgreSQL
    User->>App: BUY 10 INFY
    App->>API: { symbol, side, quantity } + Idempotency-Key
    API->>UC: place(userId, request, key)
    UC->>DB: BEGIN; SELECT account FOR UPDATE
    UC->>DB: key already used? → return the stored order
    UC->>QC: latest quote for INFY
    UC->>UC: OrderValidator + Portfolio.execute (paise)
    UC->>DB: update balance, upsert/delete holding, insert order
    UC->>DB: COMMIT
    API-->>App: 201 { order: fill price, value, realised P&L, balance after }
    App-->>User: Order executed
```

- **Atomic:** the account row is locked (`SELECT … FOR UPDATE`) for the whole check-and-fill, so two orders can't spend the same money.
- **Idempotent:** the client sends an `Idempotency-Key` (UUID) per submit. A retry or double tap returns the first result instead of filling twice. Keys are kept 24 h.
- **Price:** the fill price is the server's LTP at the moment of execution. Optionally, the client can send `expectedPricePaise` and a tolerance, and the server rejects with `PRICE_MOVED` if the price moved further than that. This is off by default, because the app's ticket is a pure market order.
- Order ids keep the app's readable form, `ORD-<time>-<random>`, with a UUID primary key behind it.
- The ticket keeps validating live on the client for instant feedback. The server's check is the one that counts.

## 7. REST API (`/api/v1`)

All requests need `Authorization: Bearer <access token>`, except auth and health.

| Method | Path | Purpose |
|---|---|---|
| POST | `/auth/register` | Email + password → tokens; creates the wallet and "My Watchlist". |
| POST | `/auth/login` | → access token (15 min) + refresh token (30 days). |
| POST | `/auth/refresh` | Rotate the refresh token (reuse of an old one revokes the family). |
| POST | `/auth/logout` | Revoke the refresh token. |
| POST | `/auth/guest` | Optional: instant demo account, like today's "Demo Trader". |
| GET | `/stocks` | The ten stocks: symbol, name, previous close. |
| GET | `/quotes?symbols=…` | Latest quotes (REST fallback to the socket). |
| GET | `/market/status` | Feed live/paused, tick rate, measured ticks/s. |
| PUT | `/admin/market/feed` | Admin: `{ ticksPerSecondPerStock, paused }`. |
| GET | `/me` | Profile + preferences. |
| PATCH | `/me/profile` | `{ displayName, initials, avatarColor }`. |
| PATCH | `/me/preferences` | `{ theme, glass, holdingsSort }`. |
| GET | `/watchlists` | All lists with their ordered symbols, plus the selected id. |
| POST | `/watchlists` | Create `{ name }`. |
| PATCH | `/watchlists/{id}` | Rename `{ name }`. |
| DELETE | `/watchlists/{id}` | Delete. |
| POST | `/watchlists/{id}/symbols` | Add `{ symbol, index? }` (index restores Undo position). |
| DELETE | `/watchlists/{id}/symbols/{symbol}` | Remove. |
| PUT | `/watchlists/{id}/symbols` | Reorder: the full ordered list `{ symbols: [...] }`. |
| POST | `/watchlists/reset` | Back to the default "My Watchlist". |
| GET | `/portfolio` | Balance and holdings (quantity, invested). |
| GET | `/portfolio/summary` | Server-valued totals: current value, invested, P&L, day's P&L. |
| POST | `/orders` | Place a market order (needs `Idempotency-Key`). |
| GET | `/orders?cursor=…&limit=50` | Order history, newest first, cursor paging. |
| GET | `/orders/{id}` | One order (the confirmation screen). |
| POST | `/portfolio/reset` | Back to ₹10,00,000, no holdings, no orders. |

- **Concurrency:** watchlists and the profile carry a `version`. Writes send `If-Match`, and a stale write gets `412`, so two devices can't silently overwrite each other.
- **Live P&L stays on the client:** holdings return quantity and invested, and the app values them with the quote stream exactly as now. `/portfolio/summary` exists for anything that needs server-side totals.

### Errors
Problem Details with a stable `code` that maps one-to-one to the app's failures:

```json
{ "type": "https://errors.example.com/insufficient-funds", "title": "Insufficient funds",
  "status": 422, "code": "INSUFFICIENT_FUNDS",
  "detail": "Insufficient funds: need ₹1,240.50 more", "shortfallPaise": 124050 }
```

Codes include `VALIDATION`, `INVALID_QUANTITY`, `INSUFFICIENT_FUNDS`, `INSUFFICIENT_HOLDINGS`,
`NOT_HELD`, `UNKNOWN_SYMBOL`, `PRICE_UNAVAILABLE`, `WATCHLIST_NAME_TAKEN`, `WATCHLIST_LIMIT`,
`VERSION_CONFLICT`, `IDEMPOTENCY_KEY_REUSED`, `UNAUTHENTICATED`, `FORBIDDEN`, `RATE_LIMITED`.

## 8. Database schema (Flyway `V1__init.sql`)

| Table | Key columns |
|---|---|
| `app_user` | `id UUID PK`, `email UNIQUE`, `password_hash`, `role`, `created_at` |
| `refresh_token` | `id`, `user_id FK`, `token_hash`, `family_id`, `expires_at`, `revoked_at` |
| `profile` | `user_id PK/FK`, `display_name`, `initials`, `avatar_color`, `theme`, `glass`, `holdings_sort`, `version` |
| `stock` | `symbol PK`, `name`, `tick_size_paise` (5), `active` |
| `daily_close` | `symbol FK`, `trade_date`, `close_paise`; PK (`symbol`, `trade_date`) |
| `account` | `user_id PK/FK`, `balance_paise BIGINT CHECK (≥ 0)`, `version` |
| `holding` | `user_id`, `symbol`; PK both; `quantity BIGINT CHECK (> 0)`, `invested_paise BIGINT` |
| `trade_order` | `id UUID PK`, `public_id UNIQUE` (`ORD-…`), `user_id`, `symbol`, `side`, `quantity`, `price_paise`, `value_paise`, `realized_pnl_paise NULL`, `balance_after_paise`, `placed_at`; index (`user_id`, `placed_at DESC`) |
| `idempotency_key` | `user_id`, `key`; PK both; `order_id`, `request_hash`, `created_at` |
| `watchlist` | `id UUID PK`, `user_id`, `name`, `position`, `version`; unique (`user_id`, `lower(name)`) |
| `watchlist_item` | `watchlist_id FK`, `symbol FK`, `position`; PK (`watchlist_id`, `symbol`) |

`CHECK` constraints back up the domain rules (no negative balance or quantity),
so a bug can't store an impossible portfolio.

## 9. Security
- Passwords hashed with **Argon2id** (or BCrypt). Login and register rate-limited per IP and per email.
- Access tokens are short-lived JWTs signed with an asymmetric key (RS256/EdDSA). The key comes from the environment or a secret manager, never the repository.
- Refresh tokens are stored hashed and rotated on every use. Reusing an old one revokes the whole family.
- The WebSocket checks the token on connect and closes when it expires. The client reconnects with a fresh one.
- Every query is scoped to the caller's user id. No endpoint takes a user id from the client.
- CORS only for the web build's origin. HTTPS only, with HSTS.
- Input limits on name lengths, list sizes and page sizes. Order quantity is capped by the domain rule.

## 10. Testing

| Level | What |
|---|---|
| Domain unit tests | Port of the app's tests: Money/Percent rounding, buy/sell maths, average price, realised P&L, sell-all, every validation message, watchlist rules, holdings valuation and sort. |
| Shared fixtures | The same input → expected output cases in a JSON file used by **both** the Dart and Java suites, so client and server rules can't drift. |
| Simulator | ₹0.05 grid, ±20 % bounds, rate accuracy, pause/resume, coalescing (200 ticks/s → ≤ 10 frames/s per client). |
| Persistence | Testcontainers Postgres: migrations, constraints, repositories. |
| Concurrency | 50 parallel buys against one wallet: no overspend, balance = start − Σ fills. Same `Idempotency-Key` twice: one order. |
| API | MockMvc/WebTestClient for every endpoint, its validation and Problem Details. |
| WebSocket | Snapshot then ticks; subscribe/unsubscribe; reconnect with sequence; expired token closes. |
| Contract | The OpenAPI spec is checked in CI; the Flutter client's API models are generated from it or tested against it. |

## 11. Flutter app changes

The app's layers make this a data-layer swap, chosen at start-up in `configureDependencies`:

| Today (local) | With the backend |
|---|---|
| `MockMarketFeedDataSource` | `WebSocketMarketFeedDataSource` implementing the same `MarketFeedDataSource` interface (ticks stream, start, pause/resume map to the admin API). |
| `PlaceMarketOrder` computes `Portfolio.execute` and commits locally | Calls `POST /orders` and applies the returned order and balance. Validation stays on the client for instant feedback. |
| Portfolio / watchlist / preferences local data sources | Remote data sources behind the same repository interfaces, keeping the local JSON as an **offline cache** so the screens still open instantly. |
| — | New: login / sign-up screens, token storage in `flutter_secure_storage`, an auth interceptor with refresh. |

- A build flavour (or a Profile › Data switch in debug builds) keeps the **offline mock mode** for demos and tests.
- Optimistic UI stays for watchlists (instant reorder and remove), rolled back if the server rejects. Orders are **not** optimistic: the confirmation shows the server's fill.

## 12. Operations
- `docker compose up` runs Postgres and the API locally. Profiles: `dev` (simulator controls open, Swagger UI), `prod`.
- Health and readiness at `/actuator/health`. Metrics: ticks/s, connected sockets, frames sent, order latency, order failures by code.
- CI (GitHub Actions): build, unit tests, Testcontainers tests, OpenAPI diff, container image.
- Deploy as one container next to a managed Postgres. A single instance is enough for this app; to scale out, see §4.2.

## 13. Milestones (one PR each, like the app)

1. **Skeleton:** Gradle project, modules, Docker Compose, Flyway baseline, Actuator, CI.
2. **Domain port:** Money, Percent, order rules, portfolio maths, watchlist rules, with the shared test fixtures.
3. **Market:** simulator, quote cache, `/stocks`, `/quotes`, WebSocket snapshot + coalesced ticks.
4. **Auth:** register, login, refresh rotation, guest account, security config.
5. **Portfolio and orders:** wallet, atomic `POST /orders` with idempotency, history paging, reset.
6. **Watchlists:** CRUD, reorder, versioning, reset.
7. **Profile and preferences.**
8. **Admin feed controls**, daily previous-close job, metrics.
9. **Flutter client:** WebSocket feed, remote repositories, login, offline cache, mock flavour kept.
10. **Hardening:** rate limits, load test of the feed and order path, docs and deployment.

## 14. Open questions
- Should each user get their own simulated market (for demos), or does everyone share one? This plan shares one.
- Keep a guest/demo login, or require sign-up?
- Should theme and glass sync across devices, or stay per device as today?
- Where does it run: which cloud, and a managed Postgres?
