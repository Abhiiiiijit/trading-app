import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

/// The few WebSocket operations the market feed needs. A seam so tests can
/// drive the feed without a network.
abstract interface class MarketSocket {
  /// Incoming text frames. Errors and done mean the connection is gone.
  Stream<dynamic> get messages;

  /// Completes when the connection is open; errors if it cannot be opened.
  Future<void> get ready;

  void send(String message);

  Future<void> close();
}

/// Opens a [MarketSocket] to [uri].
typedef MarketSocketConnector = MarketSocket Function(Uri uri);

/// [MarketSocket] over `package:web_socket_channel`, which picks the right
/// implementation for mobile, desktop and web.
final class WebSocketChannelMarketSocket implements MarketSocket {
  WebSocketChannelMarketSocket(Uri uri)
    : _channel = WebSocketChannel.connect(uri);

  final WebSocketChannel _channel;

  @override
  Stream<dynamic> get messages => _channel.stream;

  @override
  Future<void> get ready => _channel.ready;

  @override
  void send(String message) => _channel.sink.add(message);

  @override
  Future<void> close() => _channel.sink.close();
}
