import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/currency.dart';
import '../core/id_generator.dart';
import '../data/ledger_repository.dart';
import '../data/seed_data.dart';
import '../domain/debt_simplifier.dart';
import '../domain/ledger_analytics.dart';
import '../domain/models.dart';

class LedgerController extends ChangeNotifier {
  LedgerController({required this._repository})
      : _snapshot = SeedData.create();

  final LedgerRepository _repository;
  LedgerSnapshot _snapshot;
  bool _initialized = false;
  bool _isBusy = false;

  Expense? _lastDeletedExpense;
  Settlement? _lastDeletedSettlement;

  bool get initialized => _initialized;
  bool get isBusy => _isBusy;
  LedgerSnapshot get snapshot => _snapshot;

  List<Member> get members => _snapshot.members;
  List<ExpenseGroup> get groups => _snapshot.groups;
  List<Expense> get expenses => _snapshot.expenses;
  List<Settlement> get settlements => _snapshot.settlements;

  String get defaultCurrencyCode => _snapshot.defaultCurrencyCode;
  CurrencyConfig get defaultCurrency => Currencies.byCode(_snapshot.defaultCurrencyCode);
  bool get simplifyByDefault => _snapshot.simplifyByDefault;

  ThemeMode get themeMode {
    switch (_snapshot.themeModeName) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Member get currentUser => _snapshot.members.firstWhere(
        (m) => m.isCurrentUser,
        orElse: () => _snapshot.members.first,
      );

  Future<void> initialize() async {
    _isBusy = true;
    notifyListeners();
    _snapshot = await _repository.load();
    _initialized = true;
    _isBusy = false;
    notifyListeners();
  }

  Member? memberById(String id) {
    for (final m in _snapshot.members) {
      if (m.id == id) return m;
    }
    return null;
  }

  String memberName(String id, {bool short = false}) {
    final m = memberById(id);
    if (m == null) return 'Unknown';
    return short ? m.shortName : m.name;
  }

  ExpenseGroup? groupById(String id) {
    for (final g in _snapshot.groups) {
      if (g.id == id) return g;
    }
    return null;
  }

  List<Member> membersInGroup(ExpenseGroup group) {
    return group.memberIds
        .map(memberById)
        .whereType<Member>()
        .toList();
  }

  List<Expense> expensesForGroup(String groupId) {
    final list = _snapshot.expenses.where((e) => e.groupId == groupId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<Settlement> settlementsForGroup(String groupId) {
    final list = _snapshot.settlements.where((s) => s.groupId == groupId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Map<String, int> balancesForGroup(String groupId) {
    return DebtSimplifier.netBalances(
      expenses: _snapshot.expenses,
      settlements: _snapshot.settlements,
      groupId: groupId,
    );
  }

  int myBalanceInGroup(String groupId) {
    final balances = balancesForGroup(groupId);
    return balances[currentUser.id] ?? 0;
  }

  List<DebtTransfer> transfersForGroup(ExpenseGroup group) {
    if (group.simplifyDebts) {
      return DebtSimplifier.simplify(
        balances: balancesForGroup(group.id),
        currencyCode: group.currencyCode,
      );
    }
    return DebtSimplifier.pairwise(
      expenses: _snapshot.expenses,
      settlements: _snapshot.settlements,
      currencyCode: group.currencyCode,
      groupId: group.id,
    );
  }

  ({int owedToMe, int iOwe, int net}) overallSummary({String? currencyCode}) {
    return DebtSimplifier.summaryForUser(
      userId: currentUser.id,
      groups: _snapshot.groups,
      expenses: _snapshot.expenses,
      settlements: _snapshot.settlements,
      currencyCode: currencyCode ?? defaultCurrencyCode,
    );
  }

  /// Net balance between the current user and each friend across all groups
  /// using [currencyCode]. Positive = friend owes you; negative = you owe friend.
  List<({Member member, int netMinor})> friendBalances({String? currencyCode}) {
    final code = currencyCode ?? defaultCurrencyCode;
    final totals = <String, int>{};

    for (final group in _snapshot.groups.where((g) => g.currencyCode == code)) {
      final transfers = transfersForGroup(group);
      for (final t in transfers) {
        if (t.toMemberId == currentUser.id) {
          totals[t.fromMemberId] = (totals[t.fromMemberId] ?? 0) + t.amountMinor;
        } else if (t.fromMemberId == currentUser.id) {
          totals[t.toMemberId] = (totals[t.toMemberId] ?? 0) - t.amountMinor;
        }
      }
    }

    final result = _snapshot.members
        .where((m) => m.id != currentUser.id)
        .map((m) => (member: m, netMinor: totals[m.id] ?? 0))
        .toList();

    result.sort((a, b) => b.netMinor.abs().compareTo(a.netMinor.abs()));
    return result;
  }

  /// Returns signed amount in minor units that [fromId] owes [toId] in [group].
  /// Positive = [fromId] owes [toId].
  /// Negative = [toId] owes [fromId].
  /// Zero = settled between them in this group.
  int debtBetweenInGroup(ExpenseGroup group, String fromId, String toId) {
    if (fromId == toId) return 0;
    final transfers = transfersForGroup(group);
    for (final t in transfers) {
      if (t.fromMemberId == fromId && t.toMemberId == toId) {
        return t.amountMinor;
      }
      if (t.fromMemberId == toId && t.toMemberId == fromId) {
        return -t.amountMinor;
      }
    }
    return 0;
  }

  /// Finds the largest pending transfer involving the current user and [friendId]
  /// across all groups, used for one-tap Settle Up from the Friends list.
  ({ExpenseGroup group, DebtTransfer transfer})? largestTransferWithFriend(String friendId) {
    ({ExpenseGroup group, DebtTransfer transfer})? best;
    for (final group in _snapshot.groups) {
      for (final t in transfersForGroup(group)) {
        final involvesPair =
            (t.fromMemberId == friendId && t.toMemberId == currentUser.id) ||
                (t.fromMemberId == currentUser.id && t.toMemberId == friendId);
        if (!involvesPair) continue;
        if (best == null || t.amountMinor > best.transfer.amountMinor) {
          best = (group: group, transfer: t);
        }
      }
    }
    return best;
  }

  /// Updates the current user's display name and email (e.g. after Google Sign-In).
  Future<void> updateCurrentUserProfile({
    required String name,
    required String email,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;
    final updatedMembers = _snapshot.members.map((m) {
      if (!m.isCurrentUser) return m;
      return m.copyWith(name: trimmedName, email: email.trim());
    }).toList();
    await _commit(_snapshot.copyWith(members: updatedMembers));
  }

  Future<void> _commit(LedgerSnapshot next) async {
    _snapshot = next;
    notifyListeners();
    await _repository.save(next);
  }

  Future<Member> addMember({
    required String name,
    String email = '',
    String phone = '',
  }) async {
    final member = Member(
      id: IdGenerator.next('m'),
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      colorIndex: _snapshot.members.length % AppColors.avatarPalette.length,
    );
    await _commit(_snapshot.copyWith(members: [..._snapshot.members, member]));
    return member;
  }

  Future<ExpenseGroup> addGroup({
    required String name,
    required GroupType type,
    required String currencyCode,
    required List<String> memberIds,
  }) async {
    final ids = <String>{currentUser.id, ...memberIds}.toList();
    final group = ExpenseGroup(
      id: IdGenerator.next('g'),
      name: name.trim(),
      type: type,
      currencyCode: currencyCode,
      memberIds: ids,
      createdAt: DateTime.now(),
      simplifyDebts: _snapshot.simplifyByDefault,
    );
    await _commit(_snapshot.copyWith(groups: [group, ..._snapshot.groups]));
    return group;
  }

  Future<void> toggleGroupSimplify(String groupId, bool simplify) async {
    final updated = _snapshot.groups
        .map((g) => g.id == groupId ? g.copyWith(simplifyDebts: simplify) : g)
        .toList();
    await _commit(_snapshot.copyWith(groups: updated));
  }

  Future<void> addMemberToGroup(String groupId, String memberId) async {
    final updated = _snapshot.groups.map((g) {
      if (g.id != groupId) return g;
      if (g.memberIds.contains(memberId)) return g;
      return g.copyWith(memberIds: [...g.memberIds, memberId]);
    }).toList();
    await _commit(_snapshot.copyWith(groups: updated));
  }

  Future<Expense> saveExpense(Expense expense) async {
    final existingIdx = _snapshot.expenses.indexWhere((e) => e.id == expense.id);
    final nextExpenses = List<Expense>.from(_snapshot.expenses);
    if (existingIdx >= 0) {
      nextExpenses[existingIdx] = expense;
    } else {
      nextExpenses.insert(0, expense);
    }
    await _commit(_snapshot.copyWith(expenses: nextExpenses));
    return expense;
  }

  Future<void> deleteExpense(String expenseId) async {
    final idx = _snapshot.expenses.indexWhere((e) => e.id == expenseId);
    if (idx < 0) return;
    _lastDeletedExpense = _snapshot.expenses[idx];
    _lastDeletedSettlement = null;
    final next = List<Expense>.from(_snapshot.expenses)..removeAt(idx);
    await _commit(_snapshot.copyWith(expenses: next));
  }

  Future<Settlement> addSettlement({
    required String groupId,
    required String fromMemberId,
    required String toMemberId,
    required int amountMinor,
    required String currencyCode,
    required PaymentMethod method,
    DateTime? date,
    String notes = '',
  }) async {
    final settlement = Settlement(
      id: IdGenerator.next('s'),
      groupId: groupId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amountMinor: amountMinor,
      currencyCode: currencyCode,
      date: date ?? DateTime.now(),
      method: method,
      notes: notes.trim(),
    );
    await _commit(_snapshot.copyWith(settlements: [settlement, ..._snapshot.settlements]));
    return settlement;
  }

  Future<void> deleteSettlement(String settlementId) async {
    final idx = _snapshot.settlements.indexWhere((s) => s.id == settlementId);
    if (idx < 0) return;
    _lastDeletedSettlement = _snapshot.settlements[idx];
    _lastDeletedExpense = null;
    final next = List<Settlement>.from(_snapshot.settlements)..removeAt(idx);
    await _commit(_snapshot.copyWith(settlements: next));
  }

  Future<bool> undoLastDelete() async {
    if (_lastDeletedExpense != null) {
      final restored = _lastDeletedExpense!;
      _lastDeletedExpense = null;
      await _commit(_snapshot.copyWith(expenses: [restored, ..._snapshot.expenses]));
      return true;
    }
    if (_lastDeletedSettlement != null) {
      final restored = _lastDeletedSettlement!;
      _lastDeletedSettlement = null;
      await _commit(_snapshot.copyWith(settlements: [restored, ..._snapshot.settlements]));
      return true;
    }
    return false;
  }

  Future<void> setDefaultCurrency(String currencyCode) async {
    await _commit(_snapshot.copyWith(defaultCurrencyCode: currencyCode));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final name = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _commit(_snapshot.copyWith(themeModeName: name));
  }

  Future<void> setSimplifyByDefault(bool value) async {
    await _commit(_snapshot.copyWith(simplifyByDefault: value));
  }

  String exportBackupJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(_snapshot.toJson());
  }

  /// Validates and imports a full JSON backup. Returns error message or null on success.
  Future<String?> importBackupJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final parsed = LedgerSnapshot.fromJson(decoded);
      if (parsed.members.isEmpty) {
        return 'Backup must contain at least one member.';
      }
      await _commit(parsed);
      return null;
    } catch (e) {
      return 'Invalid backup JSON: $e';
    }
  }

  String exportGroupCsv(ExpenseGroup group) {
    return LedgerAnalytics.exportGroupToCsv(
      group: group,
      members: _snapshot.members,
      expenses: _snapshot.expenses,
      settlements: _snapshot.settlements,
    );
  }

  Future<void> resetDemoData() async {
    await _repository.reset();
    _snapshot = await _repository.load();
    notifyListeners();
  }
}
