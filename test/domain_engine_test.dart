import 'package:flutter_test/flutter_test.dart';
import 'package:settleflow/core/currency.dart';
import 'package:settleflow/domain/debt_simplifier.dart';
import 'package:settleflow/domain/ledger_analytics.dart';
import 'package:settleflow/domain/models.dart';
import 'package:settleflow/domain/split_calculator.dart';

void main() {
  group('CurrencyConfig', () {
    test('formats INR using Indian digit grouping and exact paise', () {
      expect(Currencies.inr.formatMinor(12450050), '₹1,24,500.50');
      expect(Currencies.inr.formatMinor(-50000, trimZeroDecimals: true), '-₹500');
      expect(Currencies.inr.formatMinor(25000, showSign: true, trimZeroDecimals: true), '+₹250');
    });

    test('formats JPY without decimals', () {
      expect(Currencies.jpy.formatMinor(12500), '¥12,500');
      expect(Currencies.jpy.parseToMinor('12500'), 12500);
      expect(Currencies.jpy.parseToMinor('125.5'), isNull);
    });

    test('parses valid decimals without floating-point drift', () {
      expect(Currencies.inr.parseToMinor('19.99'), 1999);
      expect(Currencies.inr.parseToMinor('1,200.5'), 120050);
      expect(Currencies.inr.parseToMinor('abc'), isNull);
      expect(Currencies.inr.parseToMinor('12.345'), isNull);
      expect(Currencies.inr.parseToMinor('-5'), isNull);
    });
  });

  group('SplitCalculator', () {
    test('equal split preserves exact sum on indivisible amounts', () {
      final shares = SplitCalculator.equal(
        totalMinor: 10000, // ₹100.00
        memberIds: const ['a', 'b', 'c'],
      );
      final total = shares.fold<int>(0, (acc, s) => acc + s.amountMinor);
      expect(total, 10000);
      expect(shares.map((s) => s.amountMinor).toList(), [3334, 3333, 3333]);
    });

    test('percentage split uses largest-remainder and sums exactly', () {
      final shares = SplitCalculator.byPercentages(
        totalMinor: 1001,
        percentsByMember: const {'a': 33.33, 'b': 33.33, 'c': 33.34},
      );
      final total = shares.fold<int>(0, (acc, s) => acc + s.amountMinor);
      expect(total, 1001);
      expect(
        SplitCalculator.validatePercentages(const {'a': 33.33, 'b': 33.33, 'c': 33.34}),
        isNull,
      );
      expect(
        SplitCalculator.validatePercentages(const {'a': 50, 'b': 40}),
        isNotNull,
      );
    });

    test('shares ratio split matches 2:1:1', () {
      final shares = SplitCalculator.byShares(
        totalMinor: 40000,
        sharesByMember: const {'a': 2, 'b': 1, 'c': 1},
      );
      expect(shares.firstWhere((s) => s.memberId == 'a').amountMinor, 20000);
      expect(shares.firstWhere((s) => s.memberId == 'b').amountMinor, 10000);
      expect(shares.firstWhere((s) => s.memberId == 'c').amountMinor, 10000);
    });
  });

  group('DebtSimplifier', () {
    test('simplifies chained debts into minimum transfers with zero-sum invariant', () {
      final now = DateTime(2026, 12, 1);
      final expenses = [
        // A owes B 100
        Expense(
          id: 'e1',
          groupId: 'g1',
          title: 'Lunch',
          amountMinor: 10000,
          currencyCode: 'INR',
          category: ExpenseCategory.food,
          splitMode: SplitMode.exact,
          payers: const [ExpenseShare(memberId: 'b', amountMinor: 10000)],
          splits: const [ExpenseShare(memberId: 'a', amountMinor: 10000)],
          date: now,
        ),
        // B owes C 100
        Expense(
          id: 'e2',
          groupId: 'g1',
          title: 'Cab',
          amountMinor: 10000,
          currencyCode: 'INR',
          category: ExpenseCategory.transport,
          splitMode: SplitMode.exact,
          payers: const [ExpenseShare(memberId: 'c', amountMinor: 10000)],
          splits: const [ExpenseShare(memberId: 'b', amountMinor: 10000)],
          date: now,
        ),
      ];

      final balances = DebtSimplifier.netBalances(
        expenses: expenses,
        settlements: const [],
        groupId: 'g1',
      );
      expect(balances.values.fold<int>(0, (a, b) => a + b), 0);

      final simplified = DebtSimplifier.simplify(
        balances: balances,
        currencyCode: 'INR',
      );
      // Reduced from 2 transfers (A->B, B->C) to 1 transfer (A->C)!
      expect(simplified.length, 1);
      expect(simplified.first.fromMemberId, 'a');
      expect(simplified.first.toMemberId, 'c');
      expect(simplified.first.amountMinor, 10000);

      // Recording settlement clears all balances to 0
      final settled = DebtSimplifier.netBalances(
        expenses: expenses,
        settlements: [
          Settlement(
            id: 's1',
            groupId: 'g1',
            fromMemberId: 'a',
            toMemberId: 'c',
            amountMinor: 10000,
            currencyCode: 'INR',
            date: now,
          ),
        ],
        groupId: 'g1',
      );
      expect(
        DebtSimplifier.simplify(balances: settled, currencyCode: 'INR'),
        isEmpty,
      );
    });

    test('pairwise ledger preserves direct obligations before simplification', () {
      final now = DateTime(2026, 12, 1);
      final expenses = [
        Expense(
          id: 'e1',
          groupId: 'g1',
          title: 'Lunch',
          amountMinor: 10000,
          currencyCode: 'INR',
          category: ExpenseCategory.food,
          splitMode: SplitMode.exact,
          payers: const [ExpenseShare(memberId: 'b', amountMinor: 10000)],
          splits: const [ExpenseShare(memberId: 'a', amountMinor: 10000)],
          date: now,
        ),
        Expense(
          id: 'e2',
          groupId: 'g1',
          title: 'Cab',
          amountMinor: 10000,
          currencyCode: 'INR',
          category: ExpenseCategory.transport,
          splitMode: SplitMode.exact,
          payers: const [ExpenseShare(memberId: 'c', amountMinor: 10000)],
          splits: const [ExpenseShare(memberId: 'b', amountMinor: 10000)],
          date: now,
        ),
      ];

      final direct = DebtSimplifier.pairwise(
        expenses: expenses,
        settlements: const [],
        currencyCode: 'INR',
        groupId: 'g1',
      );
      expect(direct.length, 2);
    });
  });

  group('LedgerAnalytics', () {
    test('category percentages sum to 1.0 and CSV exports cleanly', () {
      final now = DateTime(2026, 12, 1);
      final group = ExpenseGroup(
        id: 'g1',
        name: 'Trip',
        type: GroupType.trip,
        currencyCode: 'INR',
        memberIds: const ['a', 'b'],
        createdAt: now,
      );
      final members = const [
        Member(id: 'a', name: 'Alice'),
        Member(id: 'b', name: 'Bob'),
      ];
      final expenses = [
        Expense(
          id: 'e1',
          groupId: 'g1',
          title: 'Dinner, "Fancy"',
          amountMinor: 30000,
          currencyCode: 'INR',
          category: ExpenseCategory.food,
          splitMode: SplitMode.equal,
          payers: const [ExpenseShare(memberId: 'a', amountMinor: 30000)],
          splits: SplitCalculator.equal(totalMinor: 30000, memberIds: const ['a', 'b']),
          date: now,
        ),
        Expense(
          id: 'e2',
          groupId: 'g1',
          title: 'Metro',
          amountMinor: 10000,
          currencyCode: 'INR',
          category: ExpenseCategory.transport,
          splitMode: SplitMode.equal,
          payers: const [ExpenseShare(memberId: 'b', amountMinor: 10000)],
          splits: SplitCalculator.equal(totalMinor: 10000, memberIds: const ['a', 'b']),
          date: now,
        ),
      ];

      final breakdown = LedgerAnalytics.byCategory(expenses: expenses);
      final pctSum = breakdown.fold<double>(0, (acc, c) => acc + c.percentage);
      expect(pctSum, closeTo(1.0, 0.0001));

      final csv = LedgerAnalytics.exportGroupToCsv(
        group: group,
        members: members,
        expenses: expenses,
        settlements: const [],
      );
      expect(csv, contains('Type,Date,Title,Category,Currency,Amount,Paid By,Notes'));
      expect(csv, contains('"Dinner, ""Fancy"""'));
    });
  });
}
