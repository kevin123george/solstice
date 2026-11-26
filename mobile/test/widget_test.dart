import 'package:flutter_test/flutter_test.dart';
import 'package:solstice_mobile/main.dart';

void main() {
  testWidgets('Solstice mobile studio renders Focus and switches tabs cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const SolsticeMobileApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Begin Focus'), findsOneWidget);
    expect(find.text('Kyoto Rain'), findsOneWidget);

    await tester.tap(find.text('Sound'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Procedural Soundscape'), findsOneWidget);

    await tester.tap(find.text('Breathe'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Begin Guided Breath'), findsOneWidget);

    await tester.tap(find.text('Rhythm'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('12-Week Consistency'), findsOneWidget);
  });
}
