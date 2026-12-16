/// Where the optional backend lives, chosen at build time.
///
/// ```sh
/// flutter run                                                # mock feed (default)
/// flutter run --dart-define=BACKEND_URL=http://10.0.2.2:8080 # backend on the host
/// ```
///
/// With no `BACKEND_URL` the app uses the in-app mock feed and needs no setup.
/// The mode is fixed at launch so mock and server prices never mix.
final class BackendConfig {
  const BackendConfig(this.baseUrl);

  /// Reads `--dart-define=BACKEND_URL=...`; empty means mock mode.
  const BackendConfig.fromEnvironment()
    : baseUrl = const String.fromEnvironment('BACKEND_URL');

  /// HTTP(S) base URL of the backend, e.g. `http://10.0.2.2:8080`.
  final String baseUrl;

  bool get isEnabled => baseUrl.trim().isNotEmpty;

  /// The price-tick WebSocket: `http` becomes `ws`, `https` becomes `wss`,
  /// and the path is `/ws/market`.
  Uri get marketSocketUri {
    final base = Uri.parse(baseUrl.trim());
    final scheme = switch (base.scheme) {
      'https' || 'wss' => 'wss',
      'http' || 'ws' => 'ws',
      _ => throw FormatException(
        'BACKEND_URL must be http(s) or ws(s)',
        baseUrl,
      ),
    };
    final prefix = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    return base.replace(scheme: scheme, path: '$prefix/ws/market');
  }
}
