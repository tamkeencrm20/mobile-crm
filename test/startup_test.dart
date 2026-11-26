import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tamkeen_crm/main.dart';

void main() {
  testWidgets('the app starts right-to-left and loads its translations', (tester) async {
    await tester.pumpWidget(const TamkeenApp());

    // Arabic is the working language, so direction is not a per-screen
    // decision. Asserting it here means a later refactor cannot quietly flip
    // the whole product to left-to-right.
    final direction = Directionality.of(tester.element(find.byType(Scaffold)));
    expect(direction, TextDirection.rtl);

    // The bundle is read from assets at startup. Letting it settle proves the
    // asset path in pubspec.yaml resolves — a typo there fails at run time,
    // never at build time, and would otherwise surface on a salesperson's
    // phone as a screen of blank labels.
    await tester.pumpAndSettle();
    expect(find.textContaining('مفتاح ترجمة'), findsOneWidget);
  });
}
