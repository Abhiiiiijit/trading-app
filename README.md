# Candle

<img src="assets/brand/icon.png" width="72" alt="Candle app icon: three candlesticks on a midnight tile">

**Candle** is a Flutter paper-trading app with a mock market-data feed: live prices, watchlists,
a Buy/Sell ticket and a holdings view with live P&L. There is no real backend:
a simulated exchange feed runs inside the app and is the single source of all
prices.

## Feature status

| # | Feature | Status |
|---|---------|--------|
| 2 | **Live Prices**: Explore with all 10 stocks, a ticker strip and top movers, with a green/red flash on every tick | ✅ Done |
| 1 | **Watchlists**: several lists, picker and search, drag to reorder, swipe to remove, saved across restarts | ✅ Done |
| 3 | **Buy/Sell ticket**: market orders at the live price, validated against a ₹10,00,000 wallet, with an order history | ✅ Done |
| 4 | **Holdings**: live P&L per position, totals, sorting, sell from a holding | ✅ Done |
| + | **Profile**: edit profile, Light/Dark theme, glass effect, market feed controls, data resets, about | ✅ Done |

## Look and feel

- **Brand:** the app is called **Candle**. Its mark is three candlesticks (red, green, purple) on a midnight tile. The same art is the launcher icon on Android (adaptive) and iOS, the web favicon, the splash screen (light #FEF7FF, dark #0B0F16) and the mark in the app header and About screen. Sources and how to regenerate them: [`assets/brand/README.md`](assets/brand/README.md).
- **Font:** [Plus Jakarta Sans](https://github.com/tokotype/PlusJakartaSans), bundled (SIL OFL 1.1). Prices use its tabular figures.
- **Themes:** Light is Material 3 *Baseline Purple*; Dark is *Midnight* (navy surfaces, blue accent). The app follows the device setting until you pick one in **Profile › Appearance**; the choice is saved.
- **Glass:** bars, tabs and cards are frosted over soft colour glows. It can be turned off in Appearance for flat surfaces and less GPU work.
- **Logos:** real company marks for nine stocks; LT, which has no freely licensed mark, shows a neutral emblem. Sources and trademark notes are in [`assets/logos/README.md`](assets/logos/README.md).

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/explore.png" width="200" alt="Explore"><br><sub>Explore: recently viewed, top movers</sub></td>
    <td align="center"><img src="docs/screenshots/explore-light.png" width="200" alt="Explore, light theme"><br><sub>Explore in the Light theme</sub></td>
    <td align="center"><img src="docs/screenshots/watchlist.png" width="200" alt="Watchlist"><br><sub>Watchlist: drag to reorder</sub></td>
    <td align="center"><img src="docs/screenshots/search.png" width="200" alt="Search"><br><sub>Search: + adds to the watchlist</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/ticket-buy.png" width="200" alt="Buy ticket"><br><sub>Buy ticket</sub></td>
    <td align="center"><img src="docs/screenshots/ticket-validation.png" width="200" alt="Insufficient funds"><br><sub>Live validation</sub></td>
    <td align="center"><img src="docs/screenshots/confirmation.png" width="200" alt="Order confirmation"><br><sub>Order confirmation</sub></td>
    <td align="center"><img src="docs/screenshots/holdings.png" width="200" alt="Holdings"><br><sub>Holdings: live P&amp;L</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/ticket-sell.png" width="200" alt="Sell ticket"><br><sub>Sell from a holding</sub></td>
    <td align="center"><img src="docs/screenshots/orders.png" width="200" alt="Orders"><br><sub>Order history</sub></td>
    <td align="center"><img src="docs/screenshots/profile.png" width="200" alt="Profile"><br><sub>Profile</sub></td>
    <td align="center"><img src="docs/screenshots/appearance-light.png" width="200" alt="Appearance"><br><sub>Appearance: theme and glass</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/market-feed.png" width="200" alt="Market feed"><br><sub>Market feed: 0.5 to 20 ticks/s</sub></td>
  </tr>
</table>

## Download the app

Every merge to `main` builds the app for Android and iOS and publishes it to the
[**latest** release](https://github.com/Abhiiiiijit/trading-app/releases/tag/latest).
No Flutter needed.

| Platform | Download | How to install |
|---|---|---|
| Android | [`candle.apk`](https://github.com/Abhiiiiijit/trading-app/releases/download/latest/candle.apk) | Open it on the phone and allow installs from that source. Debug-signed, so it's for reviewing, not the Play Store. |
| iOS Simulator | [`candle-ios-simulator.zip`](https://github.com/Abhiiiiijit/trading-app/releases/download/latest/candle-ios-simulator.zip) | On a Mac with Xcode: unzip, boot a simulator, then drag `Runner.app` onto it (or run `xcrun simctl install booted Runner.app`). |
| iOS device | [`candle-ios-unsigned.ipa`](https://github.com/Abhiiiiijit/trading-app/releases/download/latest/candle-ios-unsigned.ipa) | Unsigned, because there is no Apple signing certificate yet. Re-sign it with your own Apple developer certificate to install it on an iPhone. |

Checksums are in `SHA256SUMS.txt` on the same release. The repository is private,
so the links work for people who have access to it.

### How the builds are made

| Workflow | Runs on | Does |
|---|---|---|
| `ci.yml` | every PR and push to `main` | Format check, analyze, tests |
| `app-builds.yml` | every PR and push to `main` | Builds the APK (Ubuntu) and the iOS device and Simulator apps (macOS). On `main`, it replaces the **latest** release with these builds. |
| `release-apk.yml` | a `v*` tag, or by hand | A numbered release (for example `v1.0.0`) with the APK |

To cut a numbered release, open **Actions › Release APK › Run workflow**, pick
`main` and enter a version such as `v1.0.0`. Pushing a tag works too:

```bash
git tag v1.0.0
```

```bash
git push origin v1.0.0
```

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

The app has two tabs in a floating bottom bar, **Stocks** and **Profile**.
On Stocks, the header (title and search) and a live ticker strip scroll away;
the section tabs **Explore · Watchlists · Holdings · Orders** stay pinned at
the top. Lists scroll underneath the bottom bar.

- **Explore:** *Recently viewed* (the last 5 tickets you opened, this session), *Top movers today* (the 4 biggest gainers or losers), a *Your portfolio* card that opens Holdings, and *All stocks* with logo, LTP, change and change %. The LTP flashes green (up) or red (down) on each tick. A banner shows when the feed is paused.
- **Search** (🔍 in the header): matches symbol or company name, symbol matches first, with the match highlighted. **+** adds a stock to the selected watchlist; **✓** means it is already there. Recent tickets show as chips.
- **Watchlists:** switch lists with the chips; **New** creates one, and **⋮** renames or deletes the selected list. **Add stocks** opens a picker with live prices. Drag ⋮⋮ to reorder; swipe a row left to remove it, with **Undo**. Tapping a row opens the Buy/Sell ticket.
- **Buy/Sell ticket:** opened from any stock row, pre-filled with that stock. It shows the live LTP (flashing on each tick), a **BUY/SELL** toggle, and a quantity field with **−**, **+** and **MAX**. Below are the estimated order value, the available balance and how many shares you hold. The button spells out the order, e.g. **BUY 10 INFY @ MARKET**. Errors appear under the field: not enough funds, selling more than you hold, quantity of 0 or more than 1,00,000, decimals.
- **Order confirmation:** fill price, order value, realised P&L (sells), balance after, order id and time. **View holdings** jumps to the Holdings section.
- **Holdings:** a summary card with current value, invested, total P&L and day's P&L (₹ and %), and available cash. Each row shows the logo, quantity, average price, the flashing LTP with the day's change, current value and P&L. The sort button sorts by symbol, current value, invested, P&L, P&L % or day's change; tap the selected field again to flip the direction. The choice is remembered. Tapping a holding opens the ticket with **SELL** selected.
- **Orders:** available cash and every executed order, newest first, with realised P&L on sells.
- **Profile:** your name and avatar, account value (cash + holdings) with shortcuts to Holdings and Orders, and:
  - **Edit profile:** display name, initials (derived from the name until you type your own) and avatar colour.
  - **Appearance:** Light or Dark, *Match device theme*, and the *Glass effect* switch.
  - **Market feed:** tick-rate presets from 0.5 to 20 ticks/s per stock, the measured rate, pause/resume, and Flutter's performance overlay.
  - **Data:** counts of holdings, orders and watchlists; *Reset portfolio* and *Reset watchlists*, each behind a confirmation dialog.
  - **About:** version, how the simulator and paper money work, credits and open-source licences.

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
| **market** | `Stock`, `Quote`, `FeedStatus`, `MarketConfig`, `MarketRepository`, market use cases | `MockMarketFeedDataSource` (the simulated exchange), stock universe, tick and stock models | `MarketBloc`, `RecentlyViewedCubit`; Explore and Search pages; ticker strip, live quote tile, live indicator |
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
- Preferences: saved theme and glass, profile validation, initials derived from the name.
- Widget tests:
  - Profile and back keeps the Stocks section; edit profile; Appearance switches theme and glass;
  - top movers follow ticks; opening a ticket adds it to Recently viewed;
  - search by symbol or name, and **+** adds to the watchlist;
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
