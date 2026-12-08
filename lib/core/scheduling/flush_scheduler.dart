import 'dart:async';

import 'package:flutter/scheduler.dart';

/// Decides when buffered realtime updates are pushed to the UI.
abstract interface class FlushScheduler {
  void schedule(void Function() callback);
}

/// Flushes once per rendered frame, so the UI never processes more updates
/// than it can draw, regardless of the incoming tick rate.
final class FrameFlushScheduler implements FlushScheduler {
  const FrameFlushScheduler();

  @override
  void schedule(void Function() callback) {
    SchedulerBinding.instance.scheduleFrameCallback((_) => callback());
  }
}

/// Flushes after a fixed delay. Used in tests and non-UI contexts.
final class TimerFlushScheduler implements FlushScheduler {
  const TimerFlushScheduler([this.delay = Duration.zero]);

  final Duration delay;

  @override
  void schedule(void Function() callback) => Timer(delay, callback);
}
