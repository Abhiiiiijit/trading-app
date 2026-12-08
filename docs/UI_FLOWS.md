# UI & Flows

Dark theme by default (light theme follows the system setting). Green/red only ever mean
price direction or Buy/Sell, and every change also carries ▲/▼ and a +/- sign.

## 1. Navigation map

```mermaid
flowchart LR
    subgraph Shell["Home shell · bottom navigation"]
        M[Markets]
        W[Watchlists]
        H[Holdings]
        O[Orders]
    end
    M -- tap row --> T[Buy/Sell ticket]
    W -- tap row --> T
    H -- tap row --> T
    W -- "+ Add stocks" --> P[Stock picker sheet]
    W -- "⋮ Rename / Delete / + New" --> D[Name dialog / Confirm dialog]
    T -- submit OK --> C[Order confirmation]
    C -- View holdings --> H
    C -- Done --> Back[(Screen that opened the ticket)]
    M -- "⚙" --> S[Debug settings]
```

All four tabs read prices from the same `MarketBloc`, which never stops while the app runs.
A tab you come back to always shows current prices.

## 2. Screens

### 2.1 Markets (Feature 2)

```
┌──────────────────────────────────────────┐
│ Markets               ● LIVE · 21 t/s  ⚙ │  App bar: live dot (grey = paused), measured ticks/sec
├──────────────────────────────────────────┤
│ SYMBOL            LTP      CHG     CHG%  │  Sticky column header (secondary text, 12sp)
├──────────────────────────────────────────┤
│ RELIANCE     2,945.35   +12.40  ▲+0.42% │  LTP cell flashes green (up) / red (down) for 350 ms
│ Reliance Industries                      │  Company name: 12sp secondary
│ TCS          3,812.05    -8.15  ▼-0.21% │
│ Tata Consultancy Services                │
│ … 10 rows, 56 dp each, divider between   │
└──────────────────────────────────────────┘
```
- Each row listens only to its own symbol, so the other rows don't rebuild when one ticks.
- Tapping a row opens the ticket for that stock.
- States: loading (before the first price) shows a skeleton; live; paused shows a "Feed paused" banner.

### 2.2 Watchlists (Feature 1)

```
┌──────────────────────────────────────────┐
│ Watchlists                             ⋮ │  ⋮ → Rename · Delete (acts on the selected list)
├──────────────────────────────────────────┤
│ (My Watchlist) ( Banks ) ( IT )  [+ New] │  Horizontally scrolling chips, selected = filled
├──────────────────────────────────────────┤
│ ≡ HDFCBANK    1,642.10   +5.20  ▲+0.32% │  ≡ drag handle → reorder
│ ≡ SBIN          812.45   -2.10  ▼-0.26% │  swipe left → remove (SnackBar with UNDO)
│ ≡ ICICIBANK   1,248.90   +0.95  ▲+0.08% │  tap → ticket
│                                          │
│                         [ + Add stocks ] │  Extended FAB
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
│ ← RELIANCE                                │
│   Reliance Industries                     │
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
│ Holdings                              ⇅  │  ⇅ opens the sort sheet
├──────────────────────────────────────────┤
│ ┌──────────────────────────────────────┐ │
│ │ Current value          Total P&L     │ │  Summary card (elevated surface)
│ │ ₹58,105.00              +₹105.00     │ │  green/red, with ▲/▼ %
│ │                         ▲ +0.18%     │ │
│ │ Invested               Day's P&L     │ │
│ │ ₹58,000.00           +₹1,270.50      │ │
│ │ ──────────────────────────────────── │ │
│ │ Available cash        ₹9,42,000.00   │ │
│ └──────────────────────────────────────┘ │
│ 2 holdings · P&L, highest first [⟳Re-sort]│  chip only when prices moved rows out of order
│ INFY                           +₹105.00  │  Line 1: symbol · P&L ₹
│ 10 sh · Avg 1,500.00           ▲ +0.70%  │  Line 2: qty · avg price · P&L %
│ LTP 1,510.50 ▼ -1.45%   Value ₹15,105.00 │  Line 3: LTP (flash) · day % · current value
│──────────────────────────────────────────│
│ ITC                              ₹0.00   │
│ 100 sh · Avg 430.00               0.00%  │
│ LTP 430.00 ▲ +0.58%     Value ₹43,000.00 │
└──────────────────────────────────────────┘
```
- Sort sheet: Symbol, Current value, Invested, P&L, P&L %, Day's change %. Tapping the selected field flips the direction. The choice is saved.
- Rows update their LTP, value and P&L on every tick, and the totals with them. Rows **don't move** on ticks; when live prices would reorder them, a **Re-sort** chip appears. Buying or selling re-sorts at once.
- Tapping a holding opens the ticket with **SELL** selected.
- Empty state: icon, "No holdings yet", and an [Explore markets] button that switches to the Markets tab.

### 2.6 Orders

```
┌──────────────────────────────────────────┐
│ Orders                                    │
│ [BUY]  RELIANCE   10 @ 2,945.35  ₹29,453.50│  Newest first; BUY chip green, SELL chip red
│        08 Dec 14:32:05                    │
│ [SELL] TCS         5 @ 3,812.05  ₹19,060.25│
└──────────────────────────────────────────┘
```
Empty state: "No orders yet".

### 2.7 Debug settings

```
┌ ← Debug settings ────────────────────────┐
│ Market feed                               │
│ Ticks / sec per stock   [====●=====]  5   │  Presets: 0.5 · 1 · 2 · 5 · 10 · 20
│ ≈ 50 ticks/sec overall · measured 49      │
│ Pause feed                         [  ○ ] │
│ Performance overlay                [  ○ ] │  Flutter raster/UI graphs
│ Data                                      │
│ Reset portfolio (₹10,00,000, no orders) → │  Confirmation dialogs
│ Reset watchlists to default             → │
└───────────────────────────────────────────┘
```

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
    S --> Q1[Markets row · BlocSelector symbol]
    S --> Q2[Watchlist row · BlocSelector symbol]
    S --> Q3[Holding row + Summary]
    R -- WatchSymbolQuote --> TK[OrderTicketCubit]
    R -- latestQuote at submit --> PO[PlaceMarketOrder]
```

### 3.3 Watchlist management
```mermaid
flowchart TD
    A[Watchlists tab] --> B{Any watchlists?}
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
    User->>Page: tap row (Markets/Watchlist/Holdings)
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
Open ⚙ and move the slider. `DebugSettingsCubit` calls `SetTickRate`, and the feed changes its emission rate
straight away. The UI still updates at most once per frame, so 200 ticks/sec doesn't freeze anything. The
app bar shows the measured rate.
