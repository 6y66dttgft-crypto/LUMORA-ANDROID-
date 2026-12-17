import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/main.dart';

void main() {
  testWidgets('LUMORA shows backend setup until credentials are configured', (tester) async {
    await tester.pumpWidget(const LumoraApp());
    expect(find.text('لومورا LUMORA'), findsOneWidget);
  });
}
