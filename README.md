<div align="center">

<img src="assets/brand/icon.png" width="96" alt="Candle app icon: three candlesticks on a midnight tile">

# Candle

**Paper trading with live prices, built in Flutter.**

Watchlists, a live market, Buy/Sell orders and a portfolio with live P&L,
powered by a simulated market feed that runs inside the app.

[![CI](https://github.com/Abhiiiiijit/trading-app/actions/workflows/ci.yml/badge.svg)](https://github.com/Abhiiiiijit/trading-app/actions/workflows/ci.yml)
[![App builds](https://github.com/Abhiiiiijit/trading-app/actions/workflows/app-builds.yml/badge.svg)](https://github.com/Abhiiiiijit/trading-app/actions/workflows/app-builds.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.50_stable-02569B?logo=flutter)
![Platforms](https://img.shields.io/badge/platforms-Android_·_iOS_·_Web-555)

<img src="docs/screenshots/explore.png" width="200" alt="Explore">&nbsp;
<img src="docs/screenshots/watchlist.png" width="200" alt="Watchlist">&nbsp;
<img src="docs/screenshots/ticket-buy.png" width="200" alt="Buy ticket">&nbsp;
<img src="docs/screenshots/holdings.png" width="200" alt="Holdings">

</div>

## Features

- **Watchlists:** create, rename and delete lists; add stocks from a picker; drag to reorder; swipe to remove.
- **Live prices:** 10 NSE stocks ticking in real time, with a green or red flash on each change. Stays smooth at stress tick rates, because updates are batched once per frame.
- **Buy/Sell:** market orders at the live price, checked against a ₹10,00,000 paper wallet, with clear inline errors.
- **Holdings:** live P&L per stock and in total, sortable, with order history.
- **Profile:** Light and Dark themes, a glass effect, and controls for the market feed speed.

Everything is saved on the device, and money is kept exact, in whole paise.

## Download

| Android | iOS Simulator | iOS device |
|:-:|:-:|:-:|
| [**candle.apk**](https://github.com/Abhiiiiijit/trading-app/releases/download/latest/candle.apk) | [candle-ios-simulator.zip](https://github.com/Abhiiiiijit/trading-app/releases/download/latest/candle-ios-simulator.zip) | [candle-ios-unsigned.ipa](https://github.com/Abhiiiiijit/trading-app/releases/download/latest/candle-ios-unsigned.ipa) |

These are built automatically on every merge to `main`. For install steps, see [Builds and releases](docs/BUILDS.md).

## Getting started

You need Flutter on the **stable** channel. Then:

```bash
flutter pub get && flutter run
```

No backend, API keys or code generation needed.

To run the tests:

```bash
flutter test
```

## Tech stack

Flutter · BLoC · Clean Architecture · get_it · shared_preferences · flutter_svg

## Project structure

```
lib/
├── app/        # app shell, navigation, theme
├── core/       # money, errors, dependency setup, shared widgets
└── features/   # market · watchlist · portfolio · order_ticket · holdings · settings
                # each split into domain / data / presentation
```

## Documentation

| Doc | What's inside |
|---|---|
| [Features](docs/FEATURES.md) | Every screen and flow, look and feel, all screenshots |
| [UI flows](docs/UI_FLOWS.md) | Wireframes, empty and error states, sequence diagrams |
| [Architecture](docs/ARCHITECTURE.md) | Layers, folder breakdown, key design decisions |
| [Testing](docs/TESTING.md) | What the test suite covers |
| [Builds and releases](docs/BUILDS.md) | Downloads, CI and how to cut a release |
| [Brand](assets/brand/README.md) | The Candle icon, splash screen and how to regenerate them |

> For learning only. Prices are simulated and no real orders are placed.
