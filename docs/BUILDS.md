# Builds and releases

[← Back to README](../README.md)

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

## How the builds are made

| Workflow | Runs on | Does |
|---|---|---|
| `ci.yml` | every PR and push to `main` | Format check, analyze, tests |
| `app-builds.yml` | every push to `main`, or by hand (not on PRs, which are gated on `ci.yml` only) | Builds the APK (Ubuntu) and the iOS device and Simulator apps (macOS). On `main`, it replaces the **latest** release with these builds. |
| `release-apk.yml` | a `v*` tag, or by hand | A numbered release (for example `v1.0.0`) with the APK |

To cut a numbered release, open **Actions › Release APK › Run workflow**, pick
`main` and enter a version such as `v1.0.0`. Pushing a tag works too:

```bash
git tag v1.0.0
```

```bash
git push origin v1.0.0
```
