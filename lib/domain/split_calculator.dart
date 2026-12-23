import 'models.dart';

/// Deterministic, integer-minor-unit split calculator.
/// Guarantees that the sum of calculated shares ALWAYS equals [totalMinor]
/// with zero floating-point rounding drift.
abstract final class SplitCalculator {
  /// Equal split across [memberIds]. Remainder minor units are distributed
  /// +1 each in deterministic sorted order of member ID.
  static List<ExpenseShare> equal({
    required int totalMinor,
    required List<String> memberIds,
  }) {
    if (totalMinor <= 0 || memberIds.isEmpty) return const [];
    final sorted = List<String>.from(memberIds)..sort();
    final base = totalMinor ~/ sorted.length;
    final remainder = totalMinor % sorted.length;

    final byId = <String, int>{};
    for (var i = 0; i < sorted.length; i++) {
      byId[sorted[i]] = base + (i < remainder ? 1 : 0);
    }

    return memberIds.map((id) => ExpenseShare(memberId: id, amountMinor: byId[id]!)).toList();
  }

  /// Validates exact amounts map. Returns null if valid, or a human-readable error.
  static String? validateExact({
    required int totalMinor,
    required Map<String, int> amountsByMember,
  }) {
    if (totalMinor <= 0) return 'Enter an amount greater than zero.';
    if (amountsByMember.isEmpty) return 'Select at least one participant.';
    var sum = 0;
    for (final v in amountsByMember.values) {
      if (v < 0) return 'Split amounts cannot be negative.';
      sum += v;
    }
    if (sum != totalMinor) {
      return 'Exact splits must add up to the total amount.';
    }
    return null;
  }

  /// Splits using percentages expressed in basis points (100.00% = 10000 bps)
  /// or standard double percentages (0..100). Uses largest-remainder allocation.
  static List<ExpenseShare> byPercentages({
    required int totalMinor,
    required Map<String, double> percentsByMember,
  }) {
    if (totalMinor <= 0 || percentsByMember.isEmpty) return const [];
    final scaled = <String, int>{};
    for (final entry in percentsByMember.entries) {
      scaled[entry.key] = (entry.value * 100).round();
    }
    return _allocateByWeights(totalMinor: totalMinor, weightsByMember: scaled);
  }

  /// Validates that percentages sum to 100.00% within ±0.01% tolerance.
  static String? validatePercentages(Map<String, double> percentsByMember) {
    if (percentsByMember.isEmpty) return 'Select at least one participant.';
    var sumBps = 0;
    for (final v in percentsByMember.values) {
      if (v < 0) return 'Percentages cannot be negative.';
      sumBps += (v * 100).round();
    }
    if ((sumBps - 10000).abs() > 1) {
      final actual = (sumBps / 100).toStringAsFixed(2);
      return 'Percentages must total 100% (currently $actual%).';
    }
    return null;
  }

  /// Splits proportionally by integer/decimal shares (ratios like 2:1:1).
  static List<ExpenseShare> byShares({
    required int totalMinor,
    required Map<String, int> sharesByMember,
  }) {
    if (totalMinor <= 0 || sharesByMember.isEmpty) return const [];
    return _allocateByWeights(totalMinor: totalMinor, weightsByMember: sharesByMember);
  }

  static String? validateShares(Map<String, int> sharesByMember) {
    if (sharesByMember.isEmpty) return 'Select at least one participant.';
    var totalWeight = 0;
    for (final v in sharesByMember.values) {
      if (v < 0) return 'Shares cannot be negative.';
      totalWeight += v;
    }
    if (totalWeight <= 0) return 'At least one participant must have a share > 0.';
    return null;
  }

  /// Largest-remainder (Hamilton) allocation using integer arithmetic only.
  /// Guarantees exact sum == [totalMinor] and deterministic tie-breaking.
  static List<ExpenseShare> _allocateByWeights({
    required int totalMinor,
    required Map<String, int> weightsByMember,
  }) {
    final entries = weightsByMember.entries.where((e) => e.value > 0).toList();
    if (entries.isEmpty) return const [];

    final totalWeight = entries.fold<int>(0, (acc, e) => acc + e.value);
    if (totalWeight <= 0) return const [];

    final floors = <String, int>{};
    final remainders = <({String id, int rem})>[];
    var allocated = 0;

    for (final e in entries) {
      final numerator = totalMinor * e.value;
      final floorVal = numerator ~/ totalWeight;
      final rem = numerator % totalWeight;
      floors[e.key] = floorVal;
      allocated += floorVal;
      remainders.add((id: e.key, rem: rem));
    }

    var leftover = totalMinor - allocated;
    remainders.sort((a, b) {
      final cmp = b.rem.compareTo(a.rem);
      return cmp != 0 ? cmp : a.id.compareTo(b.id);
    });

    for (var i = 0; i < remainders.length && leftover > 0; i++) {
      final id = remainders[i].id;
      floors[id] = floors[id]! + 1;
      leftover -= 1;
    }

    return weightsByMember.keys
        .map((id) => ExpenseShare(memberId: id, amountMinor: floors[id] ?? 0))
        .toList();
  }
}
