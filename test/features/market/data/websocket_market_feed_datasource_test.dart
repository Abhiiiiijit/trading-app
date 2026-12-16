import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/market/data/datasources/market_socket.dart';
import 'package:trading_app/features/market/data/datasources/websocket_market_feed_datasource.dart';
import 'package:trading_app/features/market/data/models/price_tick_model.dart';

/// A [MarketSocket] the test plays the server for.
class FakeSocket implements MarketSocket {
  FakeSocket({this.failToOpen = false});

  final bool failToOpen;
  final _incoming = StreamController<dynamic>();
  final sent = <Map<String, dynamic>>[];
  bool closed = false;

  @override
  Stream<dynamic> get messages => _incoming.stream;

  @override
  Future<void> get ready => failToOpen
      ? Future.error(StateError('connection refused'))
      : Future.value();

  @override
  void send(String message) =>
      sent.add(jsonDecode(message) as Map<String, dynamic>);

  @override
  Future<void> close() async {
    closed = true;
    await _incoming.close();
  }

  void serve(Map<String, dynamic> message) =>
      _incoming.add(jsonEncode(message));

  void serveRaw(String frame) => _incoming.add(frame);

  void drop() => _incoming.addError(StateError('connection reset'));

  int get subscribeCount => sent.where((m) => m['type'] == 'subscribe').length;
}

void main() {
  const opening = {'RELIANCE': 293100, 'TCS': 380000};
  final uri = Uri.parse('ws://localhost:8080/ws/market');

  late List<FakeSocket> sockets;
  late List<PriceTickModel> ticks;

  WebSocketMarketFeedDataSource feed({bool Function(int)? failAttempt}) {
    sockets = [];
    ticks = [];
    final source = WebSocketMarketFeedDataSource(
      uri: uri,
      connect: (u) {
        expect(u, uri);
        final socket = FakeSocket(
          failToOpen: failAttempt?.call(sockets.length) ?? false,
        );
        sockets.add(socket);
        return socket;
      },
    );
    source.ticks.listen(ticks.add);
    return source;
  }

  Map<String, dynamic> snapshot(int seq, Map<String, String> prices) => {
    'type': 'snapshot',
    'seq': seq,
    'quotes': [
      for (final e in prices.entries)
        {'symbol': e.key, 'price': e.value, 'open': '2931.00'},
    ],
  };

  Map<String, dynamic> batch(List<(String, String, int)> items) => {
    'type': 'ticks',
    'ticks': [
      for (final (symbol, price, seq) in items)
        {'symbol': symbol, 'price': price, 'seq': seq},
    ],
  };

  String describe(PriceTickModel t) =>
      '${t.symbol}@${t.pricePaise}#${t.sequence}';

  test('subscribes to every symbol once the socket is open', () {
    fakeAsync((async) {
      final source = feed();
      expect(source.connectionState, FeedConnectionState.idle);
      source.start(opening);
      expect(source.connectionState, FeedConnectionState.connecting);
      async.flushMicrotasks();

      expect(sockets, hasLength(1));
      expect(sockets.single.sent, [
        {
          'type': 'subscribe',
          'symbols': ['RELIANCE', 'TCS'],
        },
      ]);
      source.dispose();
    });
  });

  test('emits snapshot prices then ticks, parsed exactly from strings', () {
    fakeAsync((async) {
      final source = feed()..start(opening);
      async.flushMicrotasks();
      final socket = sockets.single;

      socket.serve(snapshot(1042, {'RELIANCE': '2945.35', 'TCS': '3812'}));
      socket.serve(
        batch([('TCS', '3812.05', 1043), ('RELIANCE', '2945.4', 1044)]),
      );
      async.flushMicrotasks();

      expect(source.connectionState, FeedConnectionState.connected);
      expect(ticks.map(describe), [
        'RELIANCE@294535#1042',
        'TCS@381200#1042',
        'TCS@381205#1043',
        'RELIANCE@294540#1044',
      ]);
      source.dispose();
    });
  });

  test('ignores ticks before the snapshot and duplicates after it', () {
    fakeAsync((async) {
      final source = feed()..start(opening);
      async.flushMicrotasks();
      final socket = sockets.single;

      socket.serve(batch([('TCS', '3800.00', 5)])); // before snapshot
      socket.serve(snapshot(10, {'TCS': '3810.00'}));
      socket.serve(batch([('TCS', '3809.00', 10)])); // already in snapshot
      socket.serve(batch([('TCS', '3811.00', 11)]));
      async.flushMicrotasks();

      expect(ticks.map(describe), ['TCS@381000#10', 'TCS@381100#11']);
      source.dispose();
    });
  });

  test('a sequence gap re-subscribes and waits for a new snapshot', () {
    fakeAsync((async) {
      final source = feed()..start(opening);
      async.flushMicrotasks();
      final socket = sockets.single;

      socket.serve(snapshot(1, {'TCS': '3800.00'}));
      socket.serve(batch([('TCS', '3801.00', 2), ('TCS', '3803.00', 4)]));
      socket.serve(batch([('TCS', '3804.00', 5)])); // dropped: resyncing
      async.flushMicrotasks();
      expect(socket.subscribeCount, 2);

      socket.serve(snapshot(7, {'TCS': '3805.00'}));
      socket.serve(batch([('TCS', '3806.00', 8)]));
      async.flushMicrotasks();

      expect(ticks.map(describe), [
        'TCS@380000#1',
        'TCS@380100#2',
        'TCS@380500#7',
        'TCS@380600#8',
      ]);
      source.dispose();
    });
  });

  test('skips malformed frames and number-typed or invalid prices', () {
    fakeAsync((async) {
      final source = feed()..start(opening);
      async.flushMicrotasks();
      final socket = sockets.single;

      socket.serve(snapshot(1, {'TCS': '3800.00'}));
      socket.serveRaw('not json');
      socket.serveRaw('[1,2]');
      socket.serve({'type': 'unknown'});
      socket.serve({
        'type': 'ticks',
        'ticks': [
          {'symbol': 'TCS', 'price': 3801.5, 'seq': 2}, // number, refused
          {'symbol': 'TCS', 'price': '38.123', 'seq': 3}, // 3 decimals
          {'symbol': 'TCS', 'price': '0.00', 'seq': 4}, // not positive
          {'symbol': 'TCS', 'price': '3802.10', 'seq': 5},
        ],
      });
      async.flushMicrotasks();

      expect(ticks.map(describe), ['TCS@380000#1', 'TCS@380210#5']);
      expect(source.connectionState, FeedConnectionState.connected);
      source.dispose();
    });
  });

  test('reconnects with 1, 2, 4, 8, 8 s backoff and re-subscribes', () {
    fakeAsync((async) {
      // Attempts 0..5 fail to open; attempt 6 succeeds.
      final source = feed(failAttempt: (n) => n < 6)..start(opening);
      async.flushMicrotasks();
      expect(sockets, hasLength(1));
      expect(source.connectionState, FeedConnectionState.reconnecting);

      for (final (seconds, expected) in [(1, 2), (2, 3), (4, 4), (8, 5)]) {
        async.elapse(Duration(seconds: seconds) - _ms);
        expect(sockets, hasLength(expected - 1), reason: 'before ${seconds}s');
        async.elapse(_ms);
        expect(sockets, hasLength(expected), reason: 'after ${seconds}s');
      }
      async.elapse(const Duration(seconds: 8)); // capped at 8 s
      expect(sockets, hasLength(6));
      async.elapse(const Duration(seconds: 8));
      expect(sockets, hasLength(7));

      final socket = sockets.last;
      expect(socket.subscribeCount, 1);
      socket.serve(snapshot(1, {'TCS': '3800.00'}));
      async.flushMicrotasks();
      expect(source.connectionState, FeedConnectionState.connected);
      source.dispose();
    });
  });

  test('a dropped connection reconnects and the backoff resets', () {
    fakeAsync((async) {
      final source = feed()..start(opening);
      async.flushMicrotasks();
      sockets.single.serve(snapshot(1, {'TCS': '3800.00'}));
      async.flushMicrotasks();

      sockets.single.drop();
      async.flushMicrotasks();
      expect(sockets.first.closed, isTrue);
      expect(source.connectionState, FeedConnectionState.reconnecting);

      async.elapse(const Duration(seconds: 1));
      expect(sockets, hasLength(2));
      sockets[1].serve(snapshot(50, {'TCS': '3850.00'}));
      async.flushMicrotasks();
      expect(source.connectionState, FeedConnectionState.connected);

      // Dropping again waits only 1 s, because the snapshot reset backoff.
      sockets[1].drop();
      async.elapse(const Duration(seconds: 1));
      expect(sockets, hasLength(3));
      expect(sockets[2].subscribeCount, 1);
      expect(ticks.map(describe), ['TCS@380000#1', 'TCS@385000#50']);
      source.dispose();
    });
  });

  test('pause drops ticks; resume asks for a fresh snapshot', () {
    fakeAsync((async) {
      final source = feed()..start(opening);
      async.flushMicrotasks();
      final socket = sockets.single;
      socket.serve(snapshot(1, {'TCS': '3800.00'}));
      async.flushMicrotasks();

      source.pause();
      expect(source.isPaused, isTrue);
      socket.serve(batch([('TCS', '3801.00', 2), ('TCS', '3802.00', 3)]));
      async.flushMicrotasks();
      expect(ticks, hasLength(1));

      source.resume();
      expect(source.isPaused, isFalse);
      expect(socket.subscribeCount, 2);
      socket.serve(snapshot(3, {'TCS': '3802.00'}));
      async.flushMicrotasks();

      expect(ticks.map(describe), ['TCS@380000#1', 'TCS@380200#3']);
      source.dispose();
    });
  });

  test('tick rate belongs to the server', () {
    final source = feed();
    final before = source.ticksPerSecondPerStock;
    source.ticksPerSecondPerStock = 20;
    expect(source.ticksPerSecondPerStock, before);
    source.dispose();
  });

  test('dispose closes the socket and stops reconnecting', () {
    fakeAsync((async) {
      final source = feed()..start(opening);
      async.flushMicrotasks();
      source.dispose();
      async.flushMicrotasks();
      expect(sockets.single.closed, isTrue);
      expect(source.connectionState, FeedConnectionState.idle);

      async.elapse(const Duration(seconds: 30));
      expect(sockets, hasLength(1));
    });
  });
}

const _ms = Duration(milliseconds: 1);
