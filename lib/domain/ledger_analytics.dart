import '../core/currency.dart';
import 'models.dart';

class CategorySpend {
  const CategorySpend({
    required this.category,
    required this.amountMinor,
    required this.percentage,
  });

  final ExpenseCategory category;
  final int amountMinor;
  final double percentage;
}

class MonthlySpend {
  const MonthlySpend({
    required this.year,
    required this.month,
    required this.amountMinor,
  });

  final int year;
  final int month;
  final int amountMinor;

  String get shortLabel {
    const names = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return names[(month - 1).clamp(0, 11)];
  }
}

abstract final class LedgerAnalytics {
  static List<CategorySpend> byCategory({
    required List<Expense> expenses,
    String? currencyCode,
  }) {
    final totals = <ExpenseCategory, int>{};
    var grandTotal = 0;

    for (final e in expenses) {
      if (currencyCode != null && e.currencyCode != currencyCode) continue;
      totals[e.category] = (totals[e.category] ?? 0) + e.amountMinor;
      grandTotal += e.amountMinor;
    }

    if (grandTotal == 0) return const [];

    final list = totals.entries
        .map(
          (entry) => CategorySpend(
            category: entry.key,
            amountMinor: entry.value,
            percentage: entry.value / grandTotal,
          ),
        )
        .toList();

    list.sort((a, b) => b.amountMinor.compareTo(a.amountMinor));
    return list;
  }

  /// Returns last [monthCount] months including [referenceDate]'s month.
  static List<MonthlySpend> lastMonths({
    required List<Expense> expenses,
    required DateTime referenceDate,
    int monthCount = 6,
    String? currencyCode,
  }) {
    final buckets = <String, int>{};
    for (final e in expenses) {
      if (currencyCode != null && e.currencyCode != currencyCode) continue;
      final key = '${e.date.year}-${e.date.month}';
      buckets[key] = (buckets[key] ?? 0) + e.amountMinor;
    }

    final result = <MonthlySpend>[];
    for (var offset = monthCount - 1; offset >= 0; offset--) {
      final dt = DateTime(referenceDate.year, referenceDate.month - offset, 1);
      final key = '${dt.year}-${dt.month}';
      result.add(
        MonthlySpend(
          year: dt.year,
          month: dt.month,
          amountMinor: buckets[key] ?? 0,
        ),
      );
    }
    return result;
  }

  static Map<String, int> totalPaidByMember({
    required List<Expense> expenses,
    String? groupId,
    String? currencyCode,
  }) {
    final map = <String, int>{};
    for (final e in expenses) {
      if (groupId != null && e.groupId != groupId) continue;
      if (currencyCode != null && e.currencyCode != currencyCode) continue;
      for (final p in e.payers) {
        map[p.memberId] = (map[p.memberId] ?? 0) + p.amountMinor;
      }
    }
    return map;
  }

  static String exportGroupToCsv({
    required ExpenseGroup group,
    required List<Member> members,
    required List<Expense> expenses,
    required List<Settlement> settlements,
  }) {
    final memberMap = {for (final m in members) m.id: m.name};
    final currency = Currencies.byCode(group.currencyCode);
    final buffer = StringBuffer();
    buffer.writeln('Type,Date,Title,Category,Currency,Amount,Paid By,Notes');

    String esc(String input) => '"${input.replaceAll('"', '""')}"';

    final groupExpenses = expenses.where((e) => e.groupId == group.id).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    for (final e in groupExpenses) {
      final dateStr =
          '${e.date.year}-${e.date.month.toString().padLeft(2, '0')}-${e.date.day.toString().padLeft(2, '0')}';
      final payers = e.payers
          .map((p) => '${memberMap[p.memberId] ?? p.memberId} (${currency.formatPlain(p.amountMinor)})')
          .join('; ');
      buffer.writeln(
        'Expense,$dateStr,${esc(e.title)},${esc(e.category.label)},${e.currencyCode},${currency.formatPlain(e.amountMinor)},${esc(payers)},${esc(e.notes)}',
      );
    }

    final groupSettlements = settlements.where((s) => s.groupId == group.id).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    for (final s in groupSettlements) {
      final dateStr =
          '${s.date.year}-${s.date.month.toString().padLeft(2, '0')}-${s.date.day.toString().padLeft(2, '0')}';
      final fromName = memberMap[s.fromMemberId] ?? s.fromMemberId;
      final toName = memberMap[s.toMemberId] ?? s.toMemberId;
      buffer.writeln(
        'Settlement,$dateStr,${esc('$fromName paid $toName')},${esc(s.method.label)},${s.currencyCode},${currency.formatPlain(s.amountMinor)},${esc(fromName)},${esc(s.notes)}',
      );
    }

    return buffer.toString();
  }
}
