# Architecture

[← Back to README](../README.md)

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

## Folder structure

### Top level

```
lib/
├── main.dart        # entry point: DI setup, font licence, runApp
├── app/             # the shell: navigation, routing, theme, glass
├── core/            # shared building blocks used by every feature
└── features/        # one folder per feature, each split into layers
```

### `app/`: the shell

```
app/
├── app.dart                   # TradingApp: MaterialApp, providers, theme mode
├── home_shell.dart            # Stocks | Profile tabs + floating bottom bar
├── stocks_screen.dart         # header, ticker strip, pinned section tabs
├── router.dart                # AppRouter: every push and section jump
├── navigation/
│   └── home_tab_cubit.dart    # current tab and Stocks section
├── theme/                     # app_theme, app_colors, app_text_styles
└── widgets/
    ├── floating_nav_bar.dart  # the glass bottom bar
    ├── glass.dart             # Glass panel + GlassBackground glows
    └── section_scaffold.dart  # keeps FABs and SnackBars above the bar
```

### `core/`: shared building blocks

| Folder | What's in it |
|---|---|
| `money/` | `Money` (integer paise), `Percent` (basis points), rounding, ₹ formatting |
| `result/`, `error/` | `Result<T>` with `Failure` types, data-layer exceptions |
| `usecase/` | The `UseCase` contract every feature implements |
| `di/` | `injection_container.dart`: the `get_it` composition root |
| `storage/` | `KeyValueStore` over `shared_preferences` |
| `scheduling/` | `FlushScheduler`: batches ticks into one UI update per frame |
| `utils/` | Clock, order-id generator, serial task queue |
| `presentation/` | `UiMessage` for one-off SnackBars |
| `widgets/` | `CandleMark`, `StockLogo`, `ChangeText`, `FlashOnChange`, `EmptyState` |

### `features/`: by layer

Every feature has the same three layers. Domain is pure Dart. Data implements
the domain's repository interfaces. Presentation only calls use cases.

| Feature | Domain | Data | Presentation |
|---|---|---|---|
| **market** | `Stock`, `Quote`, `FeedStatus`, `MarketConfig`, `MarketRepository`, market use cases | `MockMarketFeedDataSource` (the simulated exchange), optional `WebSocketMarketFeedDataSource`, stock universe, tick and stock models | `MarketBloc`, `RecentlyViewedCubit`; Explore and Search pages; ticker strip, live quote tile, live indicator |
| **watchlist** | `Watchlist`, `WatchlistRules`, `WatchlistRepository`, use cases | JSON local data source and model | `WatchlistBloc`; Watchlists page; selector, stock picker, name dialog, reset tile |
| **portfolio** | `Portfolio` (wallet + holdings), `Holding`, `Order`, `OrderSide`, `OrderValidator`, use cases | JSON local data source and model | `PortfolioBloc`; Orders page; side chip, reset tile |
| **order_ticket** | (uses portfolio's) | (none) | `OrderTicketCubit`; ticket and confirmation pages; side toggle, summary row |
| **holdings** | `HoldingValuation`, `HoldingsSummary`, `HoldingsView`, `HoldingsSort`, use cases | Saved sort preference | `HoldingsBloc`; Holdings page; holding tile, summary card, sort sheet |
| **settings** | `Appearance`, `UserProfile`, `PreferencesRepository`, use cases | Saved preferences | `PreferencesCubit`, `DebugSettingsCubit`; Profile, Edit profile, Appearance, Market feed, Data and About pages |

Inside each feature the folders are the same, for example:

```
features/market/
├── domain/
│   ├── entities/        # stock.dart, quote.dart, feed_status.dart
│   ├── repositories/    # market_repository.dart (interface)
│   ├── usecases/        # market_usecases.dart
│   └── market_config.dart
├── data/
│   ├── datasources/     # market_feed_datasource.dart (interface),
│   │                    # mock_market_feed_datasource.dart, stock_universe_…
│   ├── models/          # price_tick_model.dart, stock_model.dart
│   └── repositories/    # market_repository_impl.dart
└── presentation/
    ├── bloc/            # market_bloc / _event / _state
    ├── cubit/           # recently_viewed_cubit.dart
    ├── pages/           # explore_page.dart, search_page.dart
    └── widgets/         # ticker_strip, live_quote_tile, live_indicator
```

### How features depend on each other

```
                 market  (prices: everything builds on it)
               ▲    ▲    ▲
               │    │    │
       watchlist    │    portfolio  (wallet, orders)
                    │      ▲    ▲
                    │      │    │
                 holdings ─┘    order_ticket
```

- **holdings** values **portfolio** positions with **market** prices.
- **order_ticket** places orders through **portfolio** at the **market** price.
- Explore (market) and Profile (settings) pages also show portfolio and
  watchlist data, but only in presentation: no domain depends on them.

The `test/` folder mirrors `lib/`.

## Key design decisions

### Money is never a `double`
Prices, balances and P&L are `Money` values stored as **integer paise**. Percentages are
`Percent` values in **basis points**. Arithmetic is exact, and any division (average
cost, %) rounds half-up exactly once, at the end. The formatter uses integer
arithmetic too, so what is shown is exactly what is stored (e.g. `₹1,23,456.75`).

### Mock market feed
`MockMarketFeedDataSource` simulates an exchange:
- **Price model:** a random walk that drifts back towards each stock's opening price. Moves are snapped to the ₹0.05 tick size and capped at ±20%.
- **Rate:** `ticksPerSecondPerStock`, default `MarketConfig.defaultTicksPerSecondPerStock = 2`. It can be changed at runtime in Profile › Market feed.
- **Timing:** one periodic timer emits as many ticks as the elapsed time calls for, each to a random stock, so arrivals are bursty like a real market. Elapsed time comes from `timer.tick`, so a busy event loop doesn't slow the feed down.

### Optional WebSocket feed (backend mode)
The mock feed is the default, so `flutter run` needs no setup. Starting the app with
`--dart-define=BACKEND_URL=http://10.0.2.2:8080` swaps in `WebSocketMarketFeedDataSource`,
which implements the same `MarketFeedDataSource` interface (`BackendConfig` turns the URL
into `ws://…/ws/market`). The mode is fixed at launch, so mock and server prices never mix.
- **Protocol:** plain WebSocket, JSON text frames. The client sends `subscribe` with every symbol; the server answers with a `snapshot` and then batched `ticks`. Prices are decimal strings parsed exactly with `Money.parse`; number-typed or malformed prices are skipped.
- **Ordering:** `seq` rises by one per tick. Duplicates are ignored; a gap re-subscribes and waits for a fresh snapshot.
- **Reconnect:** on any drop it reconnects after 1, 2, 4, then 8 s (repeating), re-subscribes, and resets the backoff once a snapshot arrives. It never falls back to the mock silently.
- **Controls:** the server owns the tick rate, so the rate setting is ignored in this mode. Pause is client side; resuming asks for a fresh snapshot.

`MarketRepository` keeps the latest quote per symbol. Every screen reads prices from it,
including order execution: a market order fills at the latest quote the
repository holds when you press the button.

### Realtime without jank
- `MarketBloc` buffers incoming ticks per symbol (the newest replaces any unflushed one) and **flushes once per rendered frame**. At 200 ticks/s the UI still does at most one update per frame.
- Each row uses `BlocSelector` on **its own symbol**, inside a `RepaintBoundary`. A tick for RELIANCE rebuilds only the RELIANCE row.
- The flash animates only a background tint; the price text isn't rebuilt by the animation. Numbers use tabular figures so digits don't shift.
- Rows are keyed and bound **by symbol, not by list index**. After a drag, every row keeps showing its own stock's price. The same stock in two watchlists reads the same quote.
- Only the visible tab and section are built, so hidden ones cost nothing. A section you come back to reads the current prices straight away.
- Top movers select only the *ranking* (a string of symbols), so a tick rebuilds the grid only when the order changes; each card binds its own quote.
- The glass blur is applied only to bars, tabs and cards, never to whole lists, and can be switched off.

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
- The bloc exists only while a screen that needs it is visible (Holdings, the Explore portfolio card, Profile's account value), so a hidden one costs nothing.

### Persistence
- The portfolio (balance, holdings, last 500 orders) is saved as one versioned JSON document, so the wallet and holdings can never disagree after a restart.
- The holdings sort choice is saved too; an unreadable value falls back to the default.
- Watchlists are saved as versioned JSON through `shared_preferences`.
- Appearance (theme, glass) and the profile are saved the same way; bad values fall back to the defaults.
- Repositories keep an in-memory copy that updates **synchronously**, so drag and swipe never flicker. Writes are queued and run in order.
- First launch creates "My Watchlist". If saved data is corrupt, the app falls back to defaults and shows a message. Unknown or duplicate symbols are dropped when loading.
