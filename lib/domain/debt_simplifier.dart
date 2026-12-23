import 'models.dart';

/// Pure financial ledger calculations: net balances, minimum-transaction
/// debt simplification, and direct pairwise debt computation.
abstract final class DebtSimplifier {
  /// Returns net balance (in minor units) per member for a group & currency.
  /// Positive = member is owed money; Negative = member owes money.
  /// Invariant: sum of all values in the returned map == 0.
  static Map<String, int> netBalances({
    required List<Expense> expenses,
    required List<Settlement> settlements,
    String? groupId,
  }) {
    final balances = <String, int>{};

    for (final expense in expenses) {
      if (groupId != null && expense.groupId != groupId) continue;
      for (final p in expense.payers) {
        balances[p.memberId] = (balances[p.memberId] ?? 0) + p.amountMinor;
      }
      for (final s in expense.splits) {
        balances[s.memberId] = (balances[s.memberId] ?? 0) - s.amountMinor;
      }
    }

    for (final st in settlements) {
      if (groupId != null && st.groupId != groupId) continue;
      // Paying off debt increases payer's net balance and decreases receiver's.
      balances[st.fromMemberId] = (balances[st.fromMemberId] ?? 0) + st.amountMinor;
      balances[st.toMemberId] = (balances[st.toMemberId] ?? 0) - st.amountMinor;
    }

    return balances;
  }

  /// Greedy minimum-cash-flow simplification with deterministic tie-breaking.
  /// Reduces a complex debt graph of N members to at most N - 1 transfers.
  static List<DebtTransfer> simplify({
    required Map<String, int> balances,
    required String currencyCode,
  }) {
    final debtors = <({String id, int amount})>[];
    final creditors = <({String id, int amount})>[];

    for (final entry in balances.entries) {
      if (entry.value < 0) {
        debtors.add((id: entry.key, amount: -entry.value));
      } else if (entry.value > 0) {
        creditors.add((id: entry.key, amount: entry.value));
      }
    }

    final transfers = <DebtTransfer>[];

    int byAmountDescThenId(({String id, int amount}) a, ({String id, int amount}) b) {
      final cmp = b.amount.compareTo(a.amount);
      return cmp != 0 ? cmp : a.id.compareTo(b.id);
    }

    while (debtors.isNotEmpty && creditors.isNotEmpty) {
      debtors.sort(byAmountDescThenId);
      creditors.sort(byAmountDescThenId);

      final d = debtors.removeAt(0);
      final c = creditors.removeAt(0);
      final transferAmount = d.amount < c.amount ? d.amount : c.amount;

      if (transferAmount > 0) {
        transfers.add(
          DebtTransfer(
            fromMemberId: d.id,
            toMemberId: c.id,
            amountMinor: transferAmount,
            currencyCode: currencyCode,
          ),
        );
      }

      if (d.amount > transferAmount) {
        debtors.add((id: d.id, amount: d.amount - transferAmount));
      }
      if (c.amount > transferAmount) {
        creditors.add((id: c.id, amount: c.amount - transferAmount));
      }
    }

    return transfers;
  }

  /// Computes unsimplified direct pairwise debts (netted only per pair).
  static List<DebtTransfer> pairwise({
    required List<Expense> expenses,
    required List<Settlement> settlements,
    required String currencyCode,
    String? groupId,
  }) {
    // Key format: "lowId|highId"; value > 0 means lowId owes highId.
    final pairNet = <String, int>{};

    void addDebt(String debtor, String creditor, int amount) {
      if (debtor == creditor || amount == 0) return;
      if (debtor.compareTo(creditor) < 0) {
        final key = '$debtor|$creditor';
        pairNet[key] = (pairNet[key] ?? 0) + amount;
      } else {
        final key = '$creditor|$debtor';
        pairNet[key] = (pairNet[key] ?? 0) - amount;
      }
    }

    for (final expense in expenses) {
      if (groupId != null && expense.groupId != groupId) continue;
      final totalPaid = expense.payers.fold<int>(0, (acc, p) => acc + p.amountMinor);
      if (totalPaid <= 0) continue;

      for (final split in expense.splits) {
        var remainingOwed = split.amountMinor;
        for (var i = 0; i < expense.payers.length; i++) {
          final payer = expense.payers[i];
          final portion = i == expense.payers.length - 1
              ? remainingOwed
              : (split.amountMinor * payer.amountMinor) ~/ totalPaid;
          remainingOwed -= portion;
          addDebt(split.memberId, payer.memberId, portion);
        }
      }
    }

    for (final st in settlements) {
      if (groupId != null && st.groupId != groupId) continue;
      addDebt(st.toMemberId, st.fromMemberId, st.amountMinor);
    }

    final transfers = <DebtTransfer>[];
    final keys = pairNet.keys.toList()..sort();
    for (final key in keys) {
      final net = pairNet[key]!;
      if (net == 0) continue;
      final parts = key.split('|');
      if (net > 0) {
        transfers.add(
          DebtTransfer(
            fromMemberId: parts[0],
            toMemberId: parts[1],
            amountMinor: net,
            currencyCode: currencyCode,
          ),
        );
      } else {
        transfers.add(
          DebtTransfer(
            fromMemberId: parts[1],
            toMemberId: parts[0],
            amountMinor: -net,
            currencyCode: currencyCode,
          ),
        );
      }
    }

    return transfers;
  }

  /// Overall summary for a single user across all groups (normalized per currency).
  /// Returned record holds total owed to user, total user owes, and net.
  static ({int owedToMe, int iOwe, int net}) summaryForUser({
    required String userId,
    required List<ExpenseGroup> groups,
    required List<Expense> expenses,
    required List<Settlement> settlements,
    required String currencyCode,
  }) {
    var owedToMe = 0;
    var iOwe = 0;

    final relevantGroups = groups.where((g) => g.currencyCode == currencyCode);
    for (final group in relevantGroups) {
      final balances = netBalances(
        expenses: expenses,
        settlements: settlements,
        groupId: group.id,
      );
      final userNet = balances[userId] ?? 0;
      if (userNet > 0) {
        owedToMe += userNet;
      } else if (userNet < 0) {
        iOwe += -userNet;
      }
    }

    return (owedToMe: owedToMe, iOwe: iOwe, net: owedToMe - iOwe);
  }
}
