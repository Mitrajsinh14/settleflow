import 'package:flutter_test/flutter_test.dart';
import 'package:settleflow/data/ledger_repository.dart';
import 'package:settleflow/main.dart';
import 'package:settleflow/state/ledger_controller.dart';

void main() {
  testWidgets('SettleFlow renders dashboard and navigates all 5 tabs cleanly',
      (WidgetTester tester) async {
    final controller = LedgerController(repository: InMemoryLedgerRepository());
    await controller.initialize();

    await tester.pumpWidget(SettleFlowApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('SettleFlow'), findsOneWidget);
    expect(find.text('Add Expense'), findsOneWidget);

    await tester.tap(find.text('Groups').last);
    await tester.pumpAndSettle();
    expect(find.text('Goa Weekend'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Airbnb Villa Booking'), findsOneWidget);

    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    expect(find.text('6-month trend'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Default currency'), findsOneWidget);
  });
}
