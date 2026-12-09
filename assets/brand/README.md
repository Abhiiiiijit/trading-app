# Candle brand assets

| File | Used for |
|---|---|
| `candle.svg` | The app mark: three candlesticks on a midnight (#0B0F16) tile. Shown in the app header and About screen (`CandleMark`). |
| `candle_mark.svg` | The candlesticks alone, for adaptive-icon foregrounds and the Android 12 splash. |
| `icon.png` | 1024 px launcher icon (Android legacy, web). |
| `icon_ios.png` | 1024 px iOS icon, square and without transparency. |
| `icon_foreground.png` | Android adaptive-icon foreground, kept inside the 66 dp safe zone. |
| `splash.png` | Splash image on #FEF7FF (light) and #0B0F16 (dark). |
| `splash_android12.png` | Android 12+ splash icon, kept inside its circular mask. |

To change the art, edit the SVGs, then run:

```bash
node tool/render_brand.js
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

The settings for both generators are at the end of `pubspec.yaml`.
