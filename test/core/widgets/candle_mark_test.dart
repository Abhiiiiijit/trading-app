import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/widgets/candle_mark.dart';

void main() {
  testWidgets('renders the Candle brand art at the requested size', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Center(child: CandleMark(size: 48))),
    );

    final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(svg.width, 48);
    expect(svg.height, 48);
    expect(find.bySemanticsLabel('Candle'), findsOneWidget);
  });
}
