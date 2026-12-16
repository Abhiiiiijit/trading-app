import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../../../../core/money/money.dart';
import '../../domain/market_config.dart';
import '../models/price_tick_model.dart';
import 'market_feed_datasource.dart';
import 'market_socket.dart';

/// Where the WebSocket feed stands.
enum FeedConnectionState {
  /// Not started yet, or disposed.
  idle,

  /// First connection attempt in progress.
  connecting,

  /// A snapshot has arrived and ticks are flowing.
  connected,

  /// The connection dropped (or never opened); retrying with backoff.
  reconnecting,
}

/// Price ticks from the optional backend over a plain WebSocket.
///
/// Protocol (JSON text frames, prices as decimal strings):
///
/// ```json
/// // client → server, after connect
/// {"type":"subscribe","symbols":["RELIANCE","TCS"]}
/// // server → client, once per subscribe
/// {"type":"snapshot","seq":1042,"quotes":[{"symbol":"RELIANCE","price":"2945.35","open":"2931.00"}]}
/// // server → client, batched
/// {"type":"ticks","ticks":[{"symbol":"TCS","price":"3812.05","seq":1043}]}
/// ```
///
/// * `seq` rises by one per tick. A gap means ticks were missed, so the feed
///   subscribes again and waits for a fresh snapshot before applying more.
/// * On disconnect it reconnects with [reconnectDelays] (1, 2, 4, then 8 s
///   repeating) and re-subscribes. The delay resets once a snapshot arrives.
/// * The tick rate belongs to the server, so [ticksPerSecondPerStock] cannot
///   be changed here. Pause is client side: ticks are dropped while paused,
///   and resuming asks for a fresh snapshot so prices catch up at once.
/// * Malformed frames and ticks are skipped rather than closing the feed.
final class WebSocketMarketFeedDataSource implements MarketFeedDataSource {
  WebSocketMarketFeedDataSource({
    required this.uri,
    MarketSocketConnector? connect,
    this.reconnectDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
    ],
  }) : assert(reconnectDelays.isNotEmpty),
       _connect = connect ?? WebSocketChannelMarketSocket.new;

  /// The backend's `/ws/market` endpoint.
  final Uri uri;
  final List<Duration> reconnectDelays;

  final MarketSocketConnector _connect;
  final _ticks = StreamController<PriceTickModel>.broadcast(sync: true);
  final _states = StreamController<FeedConnectionState>.broadcast(sync: true);

  List<String> _symbols = const [];
  MarketSocket? _socket;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  int _failedAttempts = 0;
  int? _lastSequence;
  bool _awaitingSnapshot = true;
  bool _started = false;
  bool _paused = false;
  bool _disposed = false;
  FeedConnectionState _state = FeedConnectionState.idle;

  @override
  Stream<PriceTickModel> get ticks => _ticks.stream;

  /// Current connection state; changes are also on [connectionStates].
  FeedConnectionState get connectionState => _state;

  Stream<FeedConnectionState> get connectionStates => _states.stream;

  /// The server sets the rate; this reports the app default for display.
  @override
  double get ticksPerSecondPerStock =>
      MarketConfig.defaultTicksPerSecondPerStock;

  /// Ignored: the server owns the tick rate in backend mode.
  @override
  set ticksPerSecondPerStock(double value) {}

  @override
  bool get isPaused => _paused;

  @override
  void start(Map<String, int> openingPricesPaise) {
    if (_started || _disposed) return;
    _started = true;
    _symbols = List.unmodifiable(openingPricesPaise.keys);
    _open();
  }

  @override
  void pause() => _paused = true;

  @override
  void resume() {
    if (!_paused) return;
    _paused = false;
    // Ticks were dropped while paused: ask for current prices.
    if (_state == FeedConnectionState.connected) _subscribe();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _reconnectTimer?.cancel();
    _closeSocket();
    _setState(FeedConnectionState.idle);
    await _ticks.close();
    await _states.close();
  }

  void _open() {
    _setState(
      _failedAttempts == 0
          ? FeedConnectionState.connecting
          : FeedConnectionState.reconnecting,
    );
    final MarketSocket socket;
    try {
      socket = _connect(uri);
    } on Object {
      _scheduleReconnect();
      return;
    }
    _socket = socket;
    _awaitingSnapshot = true;
    _subscription = socket.messages.listen(
      _onMessage,
      onError: (Object _) => _onClosed(socket),
      onDone: () => _onClosed(socket),
      cancelOnError: true,
    );
    socket.ready.then((_) {
      if (identical(_socket, socket)) _subscribe();
    }, onError: (Object _) => _onClosed(socket));
  }

  void _subscribe() {
    _awaitingSnapshot = true;
    _socket?.send(jsonEncode({'type': 'subscribe', 'symbols': _symbols}));
  }

  void _onClosed(MarketSocket socket) {
    // A socket can report both an error and done; act once, for the current one.
    if (_disposed || !identical(_socket, socket)) return;
    _closeSocket();
    _scheduleReconnect();
  }

  /// Stops listening and closes the socket without waiting for the server's
  /// close handshake, which may never come on a dead connection.
  void _closeSocket() {
    final socket = _socket;
    final subscription = _subscription;
    _socket = null;
    _subscription = null;
    unawaited(subscription?.cancel());
    if (socket != null) {
      unawaited(socket.close().catchError((Object _) {}));
    }
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    final delay =
        reconnectDelays[min(_failedAttempts, reconnectDelays.length - 1)];
    _failedAttempts++;
    _setState(FeedConnectionState.reconnecting);
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      if (!_disposed) _open();
    });
  }

  void _onMessage(dynamic data) {
    if (data is! String) return;
    final Object? decoded;
    try {
      decoded = jsonDecode(data);
    } on FormatException {
      return;
    }
    if (decoded is! Map<String, dynamic>) return;
    switch (decoded['type']) {
      case 'snapshot':
        _onSnapshot(decoded);
      case 'ticks':
        _onTicks(decoded);
    }
  }

  void _onSnapshot(Map<String, dynamic> message) {
    final sequence = message['seq'];
    final quotes = message['quotes'];
    if (sequence is! int || quotes is! List) return;
    _lastSequence = sequence;
    _awaitingSnapshot = false;
    _failedAttempts = 0;
    _setState(FeedConnectionState.connected);
    if (_paused) return;
    for (final quote in quotes) {
      final parsed = _parse(quote, sequence: sequence);
      if (parsed != null) _ticks.add(parsed);
    }
  }

  void _onTicks(Map<String, dynamic> message) {
    final ticks = message['ticks'];
    if (_awaitingSnapshot || ticks is! List) return;
    for (final raw in ticks) {
      if (raw is! Map<String, dynamic>) continue;
      final sequence = raw['seq'];
      if (sequence is! int) continue;
      final last = _lastSequence!;
      if (sequence <= last) continue; // duplicate or older than the snapshot
      if (sequence != last + 1) {
        _subscribe(); // missed ticks: resync from a fresh snapshot
        return;
      }
      _lastSequence = sequence;
      if (_paused) continue;
      final tick = _parse(raw, sequence: sequence);
      if (tick != null) _ticks.add(tick);
    }
  }

  static PriceTickModel? _parse(Object? raw, {required int sequence}) {
    if (raw is! Map<String, dynamic>) return null;
    final symbol = raw['symbol'];
    final price = raw['price'];
    // Prices are decimal strings so they parse exactly; numbers are refused.
    if (symbol is! String || price is! String) return null;
    final int paise;
    try {
      paise = Money.parse(price).paise;
    } on FormatException {
      return null;
    }
    if (paise <= 0) return null;
    return PriceTickModel(
      symbol: symbol,
      pricePaise: paise,
      sequence: sequence,
    );
  }

  void _setState(FeedConnectionState state) {
    if (_state == state) return;
    _state = state;
    if (!_states.isClosed) _states.add(state);
  }
}
