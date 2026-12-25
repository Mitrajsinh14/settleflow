import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:settleflow/data/auth_service.dart';
import 'package:settleflow/data/ledger_repository.dart';
import 'package:settleflow/domain/models.dart';
import 'package:settleflow/main.dart';
import 'package:settleflow/presentation/screens/settle_up_screen.dart';
import 'package:settleflow/state/auth_controller.dart';
import 'package:settleflow/state/ledger_controller.dart';

void main() {
  test('debtBetweenInGroup returns signed debt direction accurately', () async {
    final controller = LedgerController(repository: InMemoryLedgerRepository());
    await controller.initialize();

    final group = controller.groups.first;
    final transfers = controller.transfersForGroup(group);
    expect(transfers, isNotEmpty);

    final sample = transfers.first;
    final forward = controller.debtBetweenInGroup(
      group,
      sample.fromMemberId,
      sample.toMemberId,
    );
    final reverse = controller.debtBetweenInGroup(
      group,
      sample.toMemberId,
      sample.fromMemberId,
    );

    expect(forward, sample.amountMinor);
    expect(reverse, -sample.amountMinor);
  });

  test('AuthController supports Google sign-in, guest mode, and sign-out', () async {
    final auth = AuthController(authService: InMemoryAuthService());
    await auth.initialize();
    expect(auth.isSignedIn, isFalse);

    final user = await auth.signInWithGoogle(
      displayName: 'Mitraj Singh',
      email: 'mitraj@example.com',
    );
    expect(auth.isSignedIn, isTrue);
    expect(user.isGoogle, isTrue);
    expect(user.email, 'mitraj@example.com');

    await auth.signOut();
    expect(auth.isSignedIn, isFalse);

    final guest = await auth.continueAsGuest();
    expect(auth.isSignedIn, isTrue);
    expect(guest.isGoogle, isFalse);
  });

  testWidgets('AuthScreen renders when signed out and enters app on Guest tap',
      (WidgetTester tester) async {
    final ledger = LedgerController(repository: InMemoryLedgerRepository());
    final auth = AuthController(authService: InMemoryAuthService());
    await ledger.initialize();
    await auth.initialize();

    await tester.pumpWidget(
      SettleFlowApp(controller: ledger, authController: auth),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue offline as Guest'), findsOneWidget);

    await tester.tap(find.text('Continue offline as Guest'));
    await tester.pumpAndSettle();

    expect(find.text('Add Expense'), findsOneWidget);
  });

  testWidgets('Smart SettleUpScreen auto-selects debtor -> creditor and warns on swap',
      (WidgetTester tester) async {
    final ledger = LedgerController(repository: InMemoryLedgerRepository());
    await ledger.initialize();

    final group = ledger.groups.first;
    final sample = ledger.transfersForGroup(group).first;

    await tester.pumpWidget(
      MaterialApp(
        home: SettleUpScreen(
          controller: ledger,
          initialGroupId: group.id,
          initialFromMemberId: sample.fromMemberId,
          initialToMemberId: sample.toMemberId,
          initialAmountMinor: sample.amountMinor,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Smart Settle Up'), findsOneWidget);
    expect(find.textContaining('Clears full balance'), findsOneWidget);

    // Swap direction -> should show reverse direction warning and Fix Direction button
    await tester.tap(find.byTooltip('Swap payer & recipient'));
    await tester.pumpAndSettle();

    expect(find.text('Fix Direction'), findsOneWidget);
  });
}
