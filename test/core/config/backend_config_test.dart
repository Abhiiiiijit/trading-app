import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/config/backend_config.dart';

void main() {
  test('no BACKEND_URL means mock mode', () {
    expect(const BackendConfig.fromEnvironment().isEnabled, isFalse);
    expect(const BackendConfig('  ').isEnabled, isFalse);
  });

  test('maps the HTTP base URL to the market WebSocket', () {
    expect(
      const BackendConfig('http://10.0.2.2:8080').marketSocketUri.toString(),
      'ws://10.0.2.2:8080/ws/market',
    );
    expect(
      const BackendConfig('https://api.example.com/').marketSocketUri
          .toString(),
      'wss://api.example.com/ws/market',
    );
    expect(
      const BackendConfig('https://example.com/trade').marketSocketUri
          .toString(),
      'wss://example.com/trade/ws/market',
    );
  });

  test('rejects other schemes', () {
    expect(
      () => const BackendConfig('ftp://host').marketSocketUri,
      throwsFormatException,
    );
  });
}
