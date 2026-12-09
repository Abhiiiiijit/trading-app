# Testing

[← Back to README](../README.md)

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
