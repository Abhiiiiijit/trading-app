# Trading App

A Flutter trading app with a mock market-data feed: live prices, watchlists,
a Buy/Sell ticket and a holdings view with live P&L. There is no real backend:
a simulated exchange feed runs inside the app and is the single source of all
prices.

## Feature status

| # | Feature | Status |
|---|---------|--------|
| 2 | **Live Prices**: market overview of 10 stocks with a green/red flash on every tick | ✅ Done |
| 1 | **Watchlists**: several lists, picker, drag to reorder, swipe to remove, saved across restarts | ✅ Done |
| 3 | **Buy/Sell ticket**: market orders at the live price, validated against a ₹10,00,000 wallet, with an order history | ✅ Done |
| 4 | **Holdings**: live P&L per position, totals, sorting, sell from a holding | ✅ Done |

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/markets.png" width="200" alt="Markets"><br><sub>Markets: live prices</sub></td>
    <td align="center"><img src="docs/screenshots/watchlist.png" width="200" alt="Watchlist"><br><sub>Watchlist: drag to reorder</sub></td>
    <td align="center"><img src="docs/screenshots/ticket-buy.png" width="200" alt="Buy ticket"><br><sub>Buy ticket</sub></td>
    <td align="center"><img src="docs/screenshots/ticket-validation.png" width="200" alt="Insufficient funds"><br><sub>Live validation</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/confirmation.png" width="200" alt="Order confirmation"><br><sub>Order confirmation</sub></td>
    <td align="center"><img src="docs/screenshots/holdings.png" width="200" alt="Holdings"><br><sub>Holdings: live P&amp;L</sub></td>
    <td align="center"><img src="docs/screenshots/holdings-resort.png" width="200" alt="Re-sort chip"><br><sub>Holdings: Re-sort chip</sub></td>
    <td align="center"><img src="docs/screenshots/ticket-sell.png" width="200" alt="Sell ticket"><br><sub>Sell from a holding</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/orders.png" width="200" alt="Orders"><br><sub>Order history</sub></td>
    <td align="center"><img src="docs/screenshots/debug-settings.png" width="200" alt="Debug settings"><br><sub>Debug settings: 20 ticks/s</sub></td>
    <td></td>
    <td></td>
  </tr>
</table>

## Run it

Requires the Flutter **stable** channel (built with Flutter 3.50 / Dart 3.14).

```bash
flutter pub get && flutter run
```

No other setup: no backend, no API keys, no code generation.

Run the tests:

```bash
flutter test
```

## Screens and flows

See [`docs/UI_FLOWS.md`](docs/UI_FLOWS.md) for wireframes of every screen, the
empty and error states, and sequence diagrams of the main flows.

- **Markets:** the 10 stocks with LTP, change and change %. The LTP cell flashes green (up) or red (down) on each tick. The app bar shows measured ticks per second, and ⚙ opens Debug settings.
- **Watchlists:** switch lists with the chips; **New**, **Rename** and **Delete** are in the ⋮ menu. **Add stocks** opens a picker with live prices. Drag ≡ to reorder; swipe a row left to remove it, with **Undo**. Tapping a row opens the Buy/Sell ticket.
- **Buy/Sell ticket:** opened from any row on Markets or a watchlist, pre-filled with that stock. It shows the live LTP (flashing on each tick), a **BUY/SELL** toggle, and a quantity field with **−**, **+** and **MAX**. Below are the estimated order value, the available balance and how many shares you hold. The button spells out the order, e.g. **BUY 10 INFY @ MARKET**. Errors appear under the field: not enough funds, selling more than you hold, quantity of 0 or more than 1,00,000, decimals.
- **Order confirmation:** fill price, order value, realised P&L (sells), balance after, order id and time. **View holdings** jumps to the Holdings tab.
- **Holdings:** a summary card with current value, invested, total P&L and day's P&L (₹ and %), and available cash. Each row shows quantity, average price, the flashing LTP with the day's change, current value and P&L. **⇅** sorts by symbol, current value, invested, P&L, P&L % or day's change; tap the selected field again to flip the direction. The choice is remembered. Tapping a holding opens the ticket with **SELL** selected.
- **Orders:** available balance and every executed order, newest first.
- **Debug settings:** tick-rate presets from 0.5 to 20 ticks/s per stock, pause/resume the feed, Flutter's performance overlay, reset portfolio and reset watchlists.

## Architecture

Clean Architecture with feature-first folders. BLoC handles presentation
state and `get_it` is the composition root.

```
Presentation (BLoC, pages, widgets)
        │  calls use cases only
        ▼
Domain (entities, repository interfaces, use cases)   ← pure Dart, no Flutter
        ▲  implemented by
        │
Data (models / JSON, data sources, repository implementations)
```

```
lib/
├── main.dart
├── app/                  # app widget, home shell, router, theme
├── core/                 # Money, Result/Failure, use-case contracts, DI,
│                         # storage, flush scheduler, shared widgets
└── features/
    ├── market/           # mock feed, MarketRepository, MarketBloc, Markets page
    ├── watchlist/        # watchlists: domain, JSON persistence, WatchlistBloc, UI
    ├── portfolio/        # wallet, holdings, orders: execution, validation,
    │                     # persistence, PortfolioBloc, Orders page
    ├── order_ticket/     # Buy/Sell ticket and confirmation (presentation only)
    ├── holdings/         # valuation, totals, sorting, HoldingsBloc, Holdings page
    └── settings/         # debug settings (tick rate, pause, overlay)
```

Each feature folder contains `domain/`, `data/` and `presentation/`. The
`test/` folder mirrors `lib/`.

## Key design decisions

### Money is never a `double`
Prices, balances and P&L are `Money` values stored as **integer paise**. Percentages are
`Percent` values in **basis points**. Arithmetic is exact, and any division (average
cost, %) rounds half-up exactly once, at the end. The formatter uses integer
arithmetic too, so what is shown is exactly what is stored (e.g. `₹1,23,456.75`).

### Mock market feed
`MockMarketFeedDataSource` simulates an exchange:
- **Price model:** a random walk that drifts back towards each stock's opening price. Moves are snapped to the ₹0.05 tick size and capped at ±20%.
- **Rate:** `ticksPerSecondPerStock`, default `MarketConfig.defaultTicksPerSecondPerStock = 2`. It can be changed at runtime in Debug settings.
- **Timing:** one periodic timer emits as many ticks as the elapsed time calls for, each to a random stock, so arrivals are bursty like a real market. Elapsed time comes from `timer.tick`, so a busy event loop doesn't slow the feed down.

`MarketRepository` keeps the latest quote per symbol. Every screen reads prices from it,
including order execution: a market order fills at the latest quote the
repository holds when you press the button.

### Realtime without jank
- `MarketBloc` buffers incoming ticks per symbol (the newest replaces any unflushed one) and **flushes once per rendered frame**. At 200 ticks/s the UI still does at most one update per frame.
- Each row uses `BlocSelector` on **its own symbol**, inside a `RepaintBoundary`. A tick for RELIANCE rebuilds only the RELIANCE row.
- The flash animates only a background tint; the price text isn't rebuilt by the animation. Numbers use tabular figures so digits don't shift.
- Rows are keyed and bound **by symbol, not by list index**. After a drag, every row keeps showing its own stock's price. The same stock in two watchlists reads the same quote.
- Only the visible tab is built, so hidden tabs cost nothing. A tab you come back to reads the current prices straight away.

### Orders execute atomically and exactly
- `Portfolio.execute` is pure domain code. A buy adds `price × qty` to the holding's invested amount; a sell removes cost **in proportion to the shares sold**, so the average price of what's left is unchanged and realised P&L is exact. A holding sold down to 0 is removed.
- The average price is derived (`invested ÷ quantity`, rounded once) rather than stored, so repeated buys never accumulate rounding drift.
- `PlaceMarketOrder` reads the LTP, re-validates and applies the new portfolio **synchronously, before its first `await`**. Nothing can change the price or the wallet between the check and the fill, and a double tap can't spend the same money twice (the ticket also ignores submits while one is in flight).
- The ticket re-validates on every tick: if the price moves past what you can afford, the button disables and the error tells you how much more you need.
- If saving fails, the repository rolls back to the previous portfolio and the ticket shows an error, so the screen never shows a trade that wasn't saved.

### Holdings stay live without jumping around
- `BuildHoldingsView` is pure domain code: it values each holding at its LTP (`LTP × qty`, P&L `= value − invested`), sorts the rows and totals them in one pass. The totals are sums of the same row figures, so the summary always equals the rows added up, to the paisa.
- `HoldingsBloc` drops ticks for stocks you don't hold before doing any work. Ticks for held stocks are buffered and valued **once per frame**, so a burst costs one recalculation. Each row and the summary select only their own slice of state: a tick rebuilds the row that moved and the totals, nothing else.
- Re-sorting on every tick would make rows jump under your finger. The shown order is a snapshot, updated when you change the sort or buy/sell. When live prices would order the rows differently, a **Re-sort** chip appears.
- A holding without a price counts at cost in the totals and is flagged, rather than silently dropped or shown as a loss.
- Day's P&L is measured against previous close for the whole position.
- The bloc exists only while the Holdings tab is visible, so a hidden tab costs nothing.

### Persistence
- The portfolio (balance, holdings, last 500 orders) is saved as one versioned JSON document, so the wallet and holdings can never disagree after a restart.
- The holdings sort choice is saved too; an unreadable value falls back to the default.
- Watchlists are saved as versioned JSON through `shared_preferences`.
- Repositories keep an in-memory copy that updates **synchronously**, so drag and swipe never flicker. Writes are queued and run in order.
- First launch creates "My Watchlist". If saved data is corrupt, the app falls back to defaults and shows a message. Unknown or duplicate symbols are dropped when loading.

## Testing

`flutter test` runs unit, bloc and widget tests:
- Money, Percent and formatting.
- Feed: tick rate, ₹0.05 grid, price bounds, pause/resume.
- `MarketBloc`: a burst of 200 ticks gives one update holding the latest prices.
- Watchlist use cases, persistence, and recovery from corrupt data.
- Portfolio: buy/sell maths, average price, realised P&L, selling everything, order validation (funds, holdings, quantity limits), atomic `PlaceMarketOrder`, persistence and rollback on a failed save.
- `OrderTicketCubit`: re-validation on ticks, MAX, side switch, submit success and failure.
- Holdings: valuation, totals equal the rows added up, unpriced rows, every sort field and direction, tie-breaks, the saved sort.
- `HoldingsBloc`: ticks for unheld stocks cause no work; a burst of 200 ticks gives one update; rows stay put on ticks and Re-sort reorders; buying adds a row in sorted position; selling everything removes it.
- Widget tests:
  - after a reorder, each row shows its own stock's ticks;
  - swipe to remove, then Undo;
  - create a list, see the empty state, add stocks with the picker;
  - delete the last list;
  - changes survive a restart;
  - tap a row → buy → confirmation → the position on Holdings → the order on Orders;
  - holdings rows and totals follow ticks; sort by P&L, Re-sort; sell a holding from its row;
  - an over-budget quantity blocks submit with a clear message;
  - the wallet and order history survive a restart.

## Stocks

RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK.
Starting prices are in `StockUniverseLocalDataSource`.
