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
| 3 | **Buy/Sell ticket**: market orders validated against an in-memory wallet | ⏳ Next |
| 4 | **Holdings**: live P&L, sorting, aggregate summary | ⏳ Planned |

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
- **Watchlists:** switch lists with the chips; **New**, **Rename** and **Delete** are in the ⋮ menu. **Add stocks** opens a picker with live prices. Drag ≡ to reorder; swipe a row left to remove it, with **Undo**. Tapping a row will open the Buy/Sell ticket (Feature 3).
- **Debug settings:** tick-rate presets from 0.5 to 20 ticks/s per stock, pause/resume the feed, Flutter's performance overlay, and reset watchlists.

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
and so will order execution.

### Realtime without jank
- `MarketBloc` buffers incoming ticks per symbol (the newest replaces any unflushed one) and **flushes once per rendered frame**. At 200 ticks/s the UI still does at most one update per frame.
- Each row uses `BlocSelector` on **its own symbol**, inside a `RepaintBoundary`. A tick for RELIANCE rebuilds only the RELIANCE row.
- The flash animates only a background tint; the price text isn't rebuilt by the animation. Numbers use tabular figures so digits don't shift.
- Rows are keyed and bound **by symbol, not by list index**. After a drag, every row keeps showing its own stock's price. The same stock in two watchlists reads the same quote.
- Only the visible tab is built, so hidden tabs cost nothing. A tab you come back to reads the current prices straight away.

### Persistence
- Watchlists are saved as versioned JSON through `shared_preferences`.
- Repositories keep an in-memory copy that updates **synchronously**, so drag and swipe never flicker. Writes are queued and run in order.
- First launch creates "My Watchlist". If saved data is corrupt, the app falls back to defaults and shows a message. Unknown or duplicate symbols are dropped when loading.

## Testing

`flutter test` runs unit, bloc and widget tests:
- Money, Percent and formatting.
- Feed: tick rate, ₹0.05 grid, price bounds, pause/resume.
- `MarketBloc`: a burst of 200 ticks gives one update holding the latest prices.
- Watchlist use cases, persistence, and recovery from corrupt data.
- Widget tests:
  - after a reorder, each row shows its own stock's ticks;
  - swipe to remove, then Undo;
  - create a list, see the empty state, add stocks with the picker;
  - delete the last list;
  - changes survive a restart.

## Stocks

RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK.
Starting prices are in `StockUniverseLocalDataSource`.
