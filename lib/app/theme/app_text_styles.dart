import 'package:flutter/widgets.dart';

/// Numeric text uses tabular figures so digits keep a constant width and
/// live prices do not jitter horizontally as they change.
abstract final class AppTextStyles {
  static const tabular = [FontFeature.tabularFigures()];

  static TextStyle numeric(TextStyle base) =>
      base.copyWith(fontFeatures: tabular);
}
