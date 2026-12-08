import 'package:flutter/widgets.dart';

/// Numeric text uses tabular figures so digits keep a constant width and
/// live prices do not jitter horizontally as they change.
abstract final class AppTextStyles {
  /// Bundled app font (assets/fonts, SIL Open Font License).
  static const fontFamily = 'PlusJakartaSans';

  static const tabular = [FontFeature.tabularFigures()];

  static TextStyle numeric(TextStyle base) =>
      base.copyWith(fontFeatures: tabular);
}
