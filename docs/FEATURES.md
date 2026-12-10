# Features

[← Back to README](../README.md)

## Feature status

| # | Feature | Status |
|---|---------|--------|
| 2 | **Live Prices**: Explore with all 10 stocks, a ticker strip and top movers, with a green/red flash on every tick | ✅ Done |
| 1 | **Watchlists**: several lists, picker and search, drag to reorder, swipe to remove, saved across restarts | ✅ Done |
| 3 | **Buy/Sell ticket**: market orders at the live price, validated against a ₹10,00,000 wallet, with an order history | ✅ Done |
| 4 | **Holdings**: live P&L per position, totals, sorting, sell from a holding | ✅ Done |
| + | **Profile**: edit profile, Light/Dark theme, glass effect, market feed controls, data resets, about | ✅ Done |

## Screens and flows

See [`UI_FLOWS.md`](UI_FLOWS.md) for wireframes of every screen, the
empty and error states, and sequence diagrams of the main flows.

The app has two tabs in a floating bottom bar, **Stocks** and **Profile**.
On Stocks, the header (title and search) and a live ticker strip scroll away;
the section tabs **Explore · Watchlists · Holdings · Orders** stay pinned at
the top. Lists scroll underneath the bottom bar.

- **Explore:** *Recently viewed* (the last 5 tickets you opened, this session), *Top movers today* (the 4 biggest gainers or losers), a *Your portfolio* card that opens Holdings, and *All stocks* with logo, LTP, change and change %. The LTP flashes green (up) or red (down) on each tick. A banner shows when the feed is paused.
- **Search** (🔍 in the header): matches symbol or company name, symbol matches first, with the match highlighted. **+** adds a stock to the selected watchlist; **✓** means it is already there. Recent tickets show as chips.
- **Watchlists:** switch lists with the chips; **New** creates one, and **⋮** renames or deletes the selected list. **Add stocks** opens a picker with each stock's logo, live price and change %; tap a row or **+** to add it, tap **✓** to take it out again, and the header counts how many are in the list. Drag ⋮⋮ to reorder; swipe a row left to remove it, with **Undo**. Tapping a row opens the Buy/Sell ticket.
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

## Look and feel

- **Brand:** the app is called **Candle**. Its mark is three candlesticks (red, green, purple) on a midnight tile. The same art is the launcher icon on Android (adaptive) and iOS, the web favicon, the splash screen (light #FEF7FF, dark #0B0F16) and the mark in the app header and About screen. Sources and how to regenerate them: [`assets/brand/README.md`](../assets/brand/README.md).
- **Font:** [Plus Jakarta Sans](https://github.com/tokotype/PlusJakartaSans), bundled (SIL OFL 1.1). Prices use its tabular figures.
- **Themes:** Light is Material 3 *Baseline Purple*; Dark is *Midnight* (navy surfaces, blue accent). The app follows the device setting until you pick one in **Profile › Appearance**; the choice is saved.
- **Glass:** bars, tabs and cards are frosted over soft colour glows. It can be turned off in Appearance for flat surfaces and less GPU work.
- **Logos:** real company marks for nine stocks; LT, which has no freely licensed mark, shows a neutral emblem. Sources and trademark notes are in [`assets/logos/README.md`](../assets/logos/README.md).

## Screenshots

<table>
  <tr>
    <td align="center"><img src="screenshots/explore.png" width="200" alt="Explore"><br><sub>Explore: recently viewed, top movers</sub></td>
    <td align="center"><img src="screenshots/explore-light.png" width="200" alt="Explore, light theme"><br><sub>Explore in the Light theme</sub></td>
    <td align="center"><img src="screenshots/watchlist.png" width="200" alt="Watchlist"><br><sub>Watchlist: drag to reorder</sub></td>
    <td align="center"><img src="screenshots/search.png" width="200" alt="Search"><br><sub>Search: + adds to the watchlist</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/ticket-buy.png" width="200" alt="Buy ticket"><br><sub>Buy ticket</sub></td>
    <td align="center"><img src="screenshots/ticket-validation.png" width="200" alt="Insufficient funds"><br><sub>Live validation</sub></td>
    <td align="center"><img src="screenshots/confirmation.png" width="200" alt="Order confirmation"><br><sub>Order confirmation</sub></td>
    <td align="center"><img src="screenshots/holdings.png" width="200" alt="Holdings"><br><sub>Holdings: live P&amp;L</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/ticket-sell.png" width="200" alt="Sell ticket"><br><sub>Sell from a holding</sub></td>
    <td align="center"><img src="screenshots/orders.png" width="200" alt="Orders"><br><sub>Order history</sub></td>
    <td align="center"><img src="screenshots/profile.png" width="200" alt="Profile"><br><sub>Profile</sub></td>
    <td align="center"><img src="screenshots/appearance-light.png" width="200" alt="Appearance"><br><sub>Appearance: theme and glass</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/market-feed.png" width="200" alt="Market feed"><br><sub>Market feed: 0.5 to 20 ticks/s</sub></td>
  </tr>
</table>

## Stocks

RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK.
Starting prices are in `StockUniverseLocalDataSource`.
