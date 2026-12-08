# UI & Flows

Font: Plus Jakarta Sans. Light theme: Material 3 Baseline Purple; Dark theme:
Midnight. The app follows the device until a theme is picked in Profile ›
Appearance. Green/red only ever mean price direction or Buy/Sell, and every
change also carries ▲/▼ and a +/- sign.

## 1. Navigation map

```mermaid
flowchart LR
    subgraph Shell["Floating bottom bar"]
        S[Stocks]
        PR[Profile]
    end
    subgraph Sections["Stocks · sticky section tabs"]
        E[Explore]
        W[Watchlists]
        H[Holdings]
        O[Orders]
    end
    S --> Sections
    S -- "🔍" --> SR[Search]
    E -- "tap row / mover / recent" --> T[Buy/Sell ticket]
    S -- "tap ticker" --> T
    SR -- tap result --> T
    SR -- "+" --> W
    W -- tap row --> T
    H -- tap row --> T
    W -- "+ Add stocks" --> P[Stock picker sheet]
    W -- "⋮ Rename / Delete, + New" --> D[Name dialog / Confirm dialog]
    T -- submit OK --> C[Order confirmation]
    C -- View holdings --> H
    C -- Done --> Back[(Screen that opened the ticket)]
    E -- "Your portfolio" --> H
    PR --> EP[Edit profile]
    PR --> AP[Appearance]
    PR --> MF[Market feed]
    PR --> DA[Data] --> RD[Reset dialogs]
    PR --> AB[About]
    PR -- "3 holdings / 5 orders" --> Sections
```

Every screen reads prices from the same `MarketBloc`, which never stops while
the app runs. A section you come back to always shows current prices.

## 2. Screens

### 2.0 Stocks shell

```
┌──────────────────────────────────────────┐
│ [↗] Stocks                            🔍 │  Header: scrolls away
│ ┌RELIANCE───────┐┌TCS──────────┐┌INFY…  │  Ticker strip: every stock, live, tap → ticket
│ │2,945.35 ▲+0.42%││3,812.05 ▼-0.21%│     │  (scrolls away with the header)
├──────────────────────────────────────────┤
│ Explore  Watchlists  Holdings  Orders    │  Section tabs: pinned, frosted, underline on
├──────────────────────────────────────────┤  the selected one
│ … selected section …                     │
│                                          │
│   ╭──────────────────────────────────╮   │  Floating bottom bar (frosted, rounded):
│   │   [▮▮] Stocks        👤 Profile   │   │  content scrolls underneath it
│   ╰──────────────────────────────────╯   │
└──────────────────────────────────────────┘
```
- Only the selected section is built.
- **Glass on** (default): radial colour glows behind the screen; bars, tabs and cards blur what is behind them. **Glass off**: plain opaque surfaces, no blur.

### 2.1 Explore (Feature 2)

```
┌──────────────────────────────────────────┐
│ Recently viewed                          │  Hidden until a ticket has been opened
│ [logo] [logo] [logo]                     │  Last 5, newest first, with change %
│  INFY   ITC  HDFCBANK                    │
│ Top movers today      (✓Gainers)(Losers) │
│ ┌──────────────────┐┌──────────────────┐ │  2×2 cards: logo, name, price, ▲/▼ %
│ │ [A] Axis Bank    ││ [H] HDFC Bank    │ │  "No stock is up on the day yet." when empty
│ │ ₹1,174.05 ▲+0.90%││ ₹1,650.55 ▲+0.51%│ │
│ └──────────────────┘└──────────────────┘ │
│ ┌ Your portfolio ───────────────────── › │  Holdings value + total P&L; tap → Holdings
│ │ ₹91,681.00  +₹2.00 ▲ 0.00% total P&L   │  "No holdings yet" before the first buy
│ All stocks                               │
│ [logo] RELIANCE               2,945.35   │  LTP flashes green (up) / red (down)
│        Reliance Industries +12.40 ▲+0.42%│
│ … 10 rows                                │
└──────────────────────────────────────────┘
```
- Each row and card listens only to its own symbol, so the others don't rebuild when one ticks.
- Paused feed: a "Market feed paused [Resume]" banner at the top.

### 2.1b Search

```
┌──────────────────────────────────────────┐
│ ←  ( 🔍 ba                          ✕ )  │  Autofocused pill field
│ 4 RESULTS                                │  "RECENT" chips + all stocks when empty
│ [logo] HDFC**BA**NK          1,658.15  ✓ │  Match highlighted; ✓ = already in the list
│ [logo] SBIN                    810.10  ⊕ │  ⊕ adds to the selected watchlist
│        State **Ba**nk of India           │
└──────────────────────────────────────────┘
```
Matches symbol or company name; symbol-prefix matches first. "No stock matches …" when nothing does.

### 2.2 Watchlists (Feature 1)

```
┌──────────────────────────────────────────┐
│ (✓My Watchlist) ( Banks ) [+ New]      ⋮ │  Chips (scroll); ⋮ → Rename · Delete the selected list
├──────────────────────────────────────────┤
│ ⋮⋮ [logo] HDFCBANK          1,642.10     │  ⋮⋮ drag handle → reorder
│           HDFC Bank      +5.20 ▲+0.32%   │
│ ⋮⋮ [logo] SBIN                812.45     │  swipe left → remove (SnackBar with UNDO)
│ ⋮⋮ [logo] ICICIBANK         1,248.90     │  tap → ticket
│                                          │
│                         [ + Add stocks ] │  Extended FAB, above the floating bar
└──────────────────────────────────────────┘
```
Empty states:
- **No watchlists at all:** icon, "Create your first watchlist", and a [Create watchlist] button.
- **Selected watchlist is empty:** icon, "No stocks in *Banks* yet", and an [Add stocks] button.

**Stock picker** (bottom sheet, 75% height):
```
┌ Add to "Banks" ───────────────── Done ┐
│ AXISBANK   Axis Bank         1,163.55  ⊕ │  tap ⊕ → added (✓), sheet stays open
│ HDFCBANK   HDFC Bank         1,642.10  ✓ │  already in list → ✓, disabled
│ … all 10 stocks, live LTP              │
└────────────────────────────────────────┘
```

**Name dialog** (used for New and Rename): a text field with inline errors ("Name can't be empty",
"A watchlist named 'Banks' already exists", "Max 30 characters") and [Cancel] [Save].
Save stays disabled while the name is invalid.

**Delete dialog:** "Delete 'Banks'? Its 3 stocks will be removed from this list." [Cancel] [Delete (red)]

### 2.3 Buy/Sell ticket (Feature 3)

```
┌──────────────────────────────────────────┐
│ ← [logo] RELIANCE                         │
│          Reliance Industries              │
├──────────────────────────────────────────┤
│           ₹2,945.35                       │  Live LTP, 28sp, flashes on every tick
│        ▲ +12.40 (+0.42%)                  │
│                                           │
│  ┌──────── BUY ────────┬──── SELL ─────┐  │  Segmented toggle (green / red when selected)
│                                           │
│  Quantity                                 │
│  ┌────────────────────────┐ [−] [+] [MAX]│  Number keyboard, whole numbers only
│  │ 10                     │               │
│  └────────────────────────┘               │
│  ⚠ Insufficient funds: need ₹1,240.50 more│  Inline error (amber), under the field
│                                           │
│  ┌─────────────────────────────────────┐  │
│  │ Est. order value      ₹29,453.50    │  │  Live: qty × current LTP
│  │ Available balance     ₹28,213.00    │  │  (Buy) / Held quantity (Sell)
│  │ Held                  5 shares      │  │
│  └─────────────────────────────────────┘  │
│                                           │
│  [        BUY 10 RELIANCE @ MARKET      ] │  Disabled while invalid; spinner while submitting
│  Executes at the live price when you tap │  Footnote, secondary text
└──────────────────────────────────────────┘
```
Validation messages:

| Input | Message |
|---|---|
| empty (after the user has typed something or tapped submit) | Enter a quantity |
| `2.5` | Quantity must be a whole number |
| `-3` / `0` | Quantity must be at least 1 |
| `abc` | Enter a valid number |
| `> 1,00,000` | Maximum 1,00,000 shares per order |
| Buy value > balance | Insufficient funds: need ₹X more (re-checked on every tick) |
| Sell with no holding | You don't hold any RELIANCE |
| Sell qty > held | You can sell at most 5 RELIANCE |

**MAX:** for Buy, fills in `balance ÷ LTP` (rounded down). For Sell, fills in the held quantity.

### 2.4 Order confirmation

```
┌──────────────────────────────────────────┐
│                   ✓                       │  Green check, scale-in animation
│            Order executed                 │
│   BUY · 10 RELIANCE @ ₹2,945.35           │  The price it actually executed at
├──────────────────────────────────────────┤
│ Order value              ₹29,453.50       │
│ Realised P&L (sell only) +₹320.50         │
│ Balance after            ₹9,70,546.50     │
│ Order ID                 ORD-LZ3K9Q2-7F3A │
│ Time                     08 Dec, 14:32:05 │
├──────────────────────────────────────────┤
│ [ View holdings ]          [   Done   ]   │
└──────────────────────────────────────────┘
```

### 2.5 Holdings (Feature 4)

```
┌──────────────────────────────────────────┐
│ ┌──────────────────────────────────────┐ │
│ │ Current value          Total P&L     │ │  Summary card (elevated surface)
│ │ ₹58,105.00              +₹105.00     │ │  green/red, with ▲/▼ %
│ │                         ▲ +0.18%     │ │
│ │ Invested               Day's P&L     │ │
│ │ ₹58,000.00           +₹1,270.50      │ │
│ │ ──────────────────────────────────── │ │
│ │ Available cash        ₹9,42,000.00   │ │
│ └──────────────────────────────────────┘ │
│ 2 holdings · P&L ↓      [⟳Re-sort]   ⇅  │  chip only when prices moved rows out of order;
│                                          │  ⇅ opens the sort sheet
│ [logo] INFY                    +₹105.00  │  Line 1: symbol · P&L ₹
│ 10 sh · Avg 1,500.00           ▲ +0.70%  │  Line 2: qty · avg price · P&L %
│ LTP 1,510.50 ▼ -1.45%   Value ₹15,105.00 │  Line 3: LTP (flash) · day % · current value
│──────────────────────────────────────────│
│ [logo] ITC                       ₹0.00   │
│ 100 sh · Avg 430.00               0.00%  │
│ LTP 430.00 ▲ +0.58%     Value ₹43,000.00 │
└──────────────────────────────────────────┘
```
- Sort sheet: Symbol, Current value, Invested, P&L, P&L %, Day's change %. Tapping the selected field flips the direction. The choice is saved.
- Rows update their LTP, value and P&L on every tick, and the totals with them. Rows **don't move** on ticks; when live prices would reorder them, a **Re-sort** chip appears. Buying or selling re-sorts at once.
- Tapping a holding opens the ticket with **SELL** selected.
- Empty state: icon, "No holdings yet", and an [Explore stocks] button that switches to Explore.

### 2.6 Orders

```
┌──────────────────────────────────────────┐
│ Available cash              ₹9,08,321.00 │
│ [logo] [BUY] HDFCBANK      20 @ 1,648.85 │  Newest first; BUY chip green, SELL chip red
│        08 Dec, 18:41:55       ₹32,977.00 │
│ [logo] [SELL] TCS           5 @ 3,812.05 │
│        08 Dec, 18:43:10       ₹19,060.25 │
│        Realised P&L +₹120.50             │  Sells only, on its own line
└──────────────────────────────────────────┘
```
Empty state: "No orders yet" and [Explore stocks].

### 2.7 Profile

```
┌──────────────────────────────────────────┐
│ Profile                                   │  No back arrow: it is a tab
│ (DT) Demo Trader                        › │  → Edit profile
│      Paper trading account · Edit profile │
│ ┌ Account value ───────────────────────┐ │  Cash + holdings at live prices
│ │ ₹10,00,370.50                         │ │
│ │ Cash ₹9,08,321.00 · Holdings ₹92,049.50│ │
│ │ [ 3 holdings ]      [ 3 orders ]      │ │  → that Stocks section
│ └───────────────────────────────────────┘ │
│ SETTINGS                                  │
│ [🎨] Appearance   Light or Dark, font…  › │
│ [📡] Market feed  Simulator speed…      › │
│ [🗄] Data         Reset portfolio or…   › │
│ [ⓘ] About        Version, how it works › │
└──────────────────────────────────────────┘
```

**Edit profile:** avatar preview; *Display name* (required, max 30); *Initials*
(max 2, follow the name until edited); *Account type* (locked: Paper trading);
five avatar colours; [Cancel] [Save]. An invalid name shows its error under the field.

**Appearance:** Light and Dark preview cards (radio); *Match device theme*
switch; *Glass effect* switch; Text: font name and a tabular-numbers sample.

**Market feed:**
```
┌ ← Market feed ───────────────────────────┐
│ (•) Feed live                             │  Status card: "Feed paused" when paused
│     10 stocks · 20 ticks in the last second│
│ SIMULATOR                                 │
│ Ticks / sec per stock   [====●=====]  5   │  Presets: 0.5 · 1 · 2 · 5 · 10 · 20
│ ≈ 50 ticks/sec overall · measured 49      │
│ Pause feed                         [  ○ ] │
│ Performance overlay                [  ○ ] │  Flutter raster/UI graphs
└───────────────────────────────────────────┘
```

**Data:** counts of holdings, orders and watchlists; *Reset portfolio*
(₹10,00,000, no holdings or orders) and *Reset watchlists to default*, each
behind a confirmation dialog.

**About:** app icon, version, how it works (simulated prices, paper money,
saved on device), credits (logos, font) and the open-source licences page.

## 3. Flows

### 3.1 App start / restart restore
```mermaid
sequenceDiagram
    participant Main
    participant DI as DI container
    participant Repo as Repositories
    participant Store as SharedPreferences
    participant UI
    Main->>DI: init()
    DI->>Repo: WatchlistRepository.load(), PortfolioRepository.load()
    Repo->>Store: read JSON (versioned)
    alt nothing saved (first launch)
        Repo-->>Repo: seed "My Watchlist" + ₹10,00,000 wallet
    else corrupt data
        Repo-->>Repo: fall back to defaults, report StorageFailure (SnackBar)
    end
    DI->>Repo: MarketRepository.start() (mock feed begins ticking)
    Main->>UI: runApp → blocs read the in-memory state at once (no spinner)
```

### 3.2 Live price pipeline (one source of truth)
```mermaid
flowchart LR
    F[MockMarketFeedDataSource<br/>random walk in paise, N ticks/s] --> R[MarketRepositoryImpl<br/>latest Quote cache]
    R -- Stream&lt;Quote&gt; --> MB[MarketBloc<br/>keeps only the latest tick per symbol]
    MB -- "flush once per frame" --> S[(MarketState)]
    S --> Q1[Explore row · ticker · mover card · BlocSelector symbol]
    S --> Q2[Watchlist row · BlocSelector symbol]
    S --> Q3[Holding row + Summary]
    R -- WatchSymbolQuote --> TK[OrderTicketCubit]
    R -- latestQuote at submit --> PO[PlaceMarketOrder]
```

### 3.3 Watchlist management
```mermaid
flowchart TD
    A[Watchlists section] --> B{Any watchlists?}
    B -- No --> E1[Empty state] -- Create --> N[Name dialog]
    B -- Yes --> L[Selected list]
    L -- "+ New" --> N
    N -- valid name --> C[CreateWatchlist → saved → new chip selected]
    L -- "⋮ Rename" --> N2[Name dialog prefilled] --> RN[RenameWatchlist]
    L -- "⋮ Delete" --> CD[Confirm] --> DL[DeleteWatchlist → select neighbour or empty state]
    L -- "+ Add stocks" --> PK[Picker] -- tap stock --> AD[AddStockToWatchlist → row appears, starts receiving ticks]
    L -- drag ≡ --> RO[ReorderWatchlistStocks → order saved; row stays bound to its symbol]
    L -- swipe --> RM[RemoveStockFromWatchlist → row disposed, no more ticks] --> U{UNDO?}
    U -- yes --> AD2[Re-add at the same position]
```

### 3.4 Place an order
```mermaid
sequenceDiagram
    actor User
    participant Page as OrderTicketPage
    participant Cubit as OrderTicketCubit
    participant Place as PlaceMarketOrder
    participant MR as MarketRepository
    participant PR as PortfolioRepository
    User->>Page: tap row (Explore/Search/Watchlist/Holdings)
    Page->>Cubit: create(symbol)
    loop every tick / keystroke / side change
        Cubit->>Cubit: ValidateOrder(side, qty, live quote, portfolio)
        Cubit-->>Page: LTP, est. value, inline error, submit enabled?
    end
    User->>Page: Submit
    Page->>Cubit: submit() (ignored if already submitting)
    Cubit->>Place: (symbol, side, qty)
    Place->>MR: latestQuote(symbol)  ← price at submit time
    Place->>Place: validate again → Portfolio.execute() (int paise)
    Place->>PR: commit(new portfolio) — memory now, then one JSON write
    alt success
        Place-->>Cubit: Success(order)
        Cubit-->>Page: status = success → replace with Confirmation
        PR-->>Holdings: stream update (row added / qty+avg updated / removed at 0)
    else validation or storage failure
        Place-->>Cubit: Err(failure) → inline error, stay on ticket
    end
```

### 3.5 Holdings live update and sort
```mermaid
flowchart LR
    T[Tick] --> H{Symbol held?}
    H -- no --> X[Dropped, no work]
    H -- yes --> B[HoldingsBloc buffer] --> F[Once per frame: BuildHoldingsView]
    F --> Row[Only the moved row rebuilds]
    F --> Sum[Summary = sum of the same rows]
    F --> S{Live order differs from shown order?}
    S -- yes --> C[Show Re-sort chip]
    S -- no --> N[Nothing else]
    C -- tap --> R[Apply new order]
```

### 3.6 Changing the tick rate
Open Profile › Market feed and move the slider. `DebugSettingsCubit` calls
`SetTickRate`, and the feed changes its emission rate straight away. The UI
still updates at most once per frame, so 200 ticks/sec doesn't freeze
anything. The status card shows the measured rate.

### 3.7 Theme and glass
```mermaid
flowchart LR
    A[Appearance] -- "Light / Dark card" --> P[PreferencesCubit.setTheme]
    A -- "Match device theme" --> P
    A -- "Glass effect" --> G[PreferencesCubit.setGlass]
    P --> S[(SaveAppearance → shared_preferences)]
    G --> S
    P --> M[MaterialApp themeMode]
    G --> GL[Glass / GlassBackground widgets: blur or flat]
```
