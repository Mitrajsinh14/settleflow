import 'package:flutter/material.dart';

enum ExpenseCategory {
  food('Food & Dining', Icons.restaurant_rounded, Color(0xFFD96B27)),
  groceries('Groceries', Icons.shopping_basket_rounded, Color(0xFF2E7D32)),
  transport('Transport', Icons.directions_car_rounded, Color(0xFF1E6B9E)),
  stay('Stay & Rent', Icons.home_rounded, Color(0xFF5B4B8A)),
  utilities('Utilities', Icons.bolt_rounded, Color(0xFFB86E00)),
  entertainment('Entertainment', Icons.movie_rounded, Color(0xFF9E3A4D)),
  shopping('Shopping', Icons.shopping_bag_rounded, Color(0xFF1F6E7A)),
  other('Other', Icons.receipt_long_rounded, Color(0xFF5C6573));

  const ExpenseCategory(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;

  static ExpenseCategory fromName(String? value) {
    return ExpenseCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => ExpenseCategory.other,
    );
  }
}

enum SplitMode {
  equal('Equal'),
  exact('Exact'),
  percentage('Percent'),
  shares('Shares');

  const SplitMode(this.label);
  final String label;

  static SplitMode fromName(String? value) {
    return SplitMode.values.firstWhere(
      (m) => m.name == value,
      orElse: () => SplitMode.equal,
    );
  }
}

enum RecurrenceRule {
  none('One-time'),
  weekly('Weekly'),
  biweekly('Every 2 weeks'),
  monthly('Monthly'),
  yearly('Yearly');

  const RecurrenceRule(this.label);
  final String label;

  static RecurrenceRule fromName(String? value) {
    return RecurrenceRule.values.firstWhere(
      (r) => r.name == value,
      orElse: () => RecurrenceRule.none,
    );
  }
}

enum GroupType {
  home('Home', Icons.home_work_rounded),
  trip('Trip', Icons.flight_takeoff_rounded),
  couple('Couple', Icons.favorite_rounded),
  friends('Friends', Icons.groups_rounded),
  work('Work', Icons.work_rounded),
  other('Other', Icons.folder_rounded);

  const GroupType(this.label, this.icon);
  final String label;
  final IconData icon;

  static GroupType fromName(String? value) {
    return GroupType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => GroupType.other,
    );
  }
}

enum PaymentMethod {
  upi('UPI'),
  bankTransfer('Bank Transfer'),
  cash('Cash'),
  card('Card'),
  other('Other');

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod fromName(String? value) {
    return PaymentMethod.values.firstWhere(
      (m) => m.name == value,
      orElse: () => PaymentMethod.upi,
    );
  }
}

class Member {
  const Member({
    required this.id,
    required this.name,
    this.email = '',
    this.phone = '',
    this.colorIndex = 0,
    this.isCurrentUser = false,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final int colorIndex;
  final bool isCurrentUser;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String get shortName {
    if (isCurrentUser) return 'You';
    final first = name.trim().split(RegExp(r'\s+')).first;
    return first.isEmpty ? name : first;
  }

  Member copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    int? colorIndex,
    bool? isCurrentUser,
  }) {
    return Member(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      colorIndex: colorIndex ?? this.colorIndex,
      isCurrentUser: isCurrentUser ?? this.isCurrentUser,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'colorIndex': colorIndex,
        'isCurrentUser': isCurrentUser,
      };

  factory Member.fromJson(Map<String, dynamic> json) => Member(
        id: json['id'] as String,
        name: json['name'] as String,
        email: (json['email'] as String?) ?? '',
        phone: (json['phone'] as String?) ?? '',
        colorIndex: (json['colorIndex'] as int?) ?? 0,
        isCurrentUser: (json['isCurrentUser'] as bool?) ?? false,
      );
}

class ExpenseGroup {
  const ExpenseGroup({
    required this.id,
    required this.name,
    required this.type,
    required this.currencyCode,
    required this.memberIds,
    required this.createdAt,
    this.simplifyDebts = true,
  });

  final String id;
  final String name;
  final GroupType type;
  final String currencyCode;
  final List<String> memberIds;
  final DateTime createdAt;
  final bool simplifyDebts;

  ExpenseGroup copyWith({
    String? id,
    String? name,
    GroupType? type,
    String? currencyCode,
    List<String>? memberIds,
    DateTime? createdAt,
    bool? simplifyDebts,
  }) {
    return ExpenseGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      currencyCode: currencyCode ?? this.currencyCode,
      memberIds: memberIds ?? this.memberIds,
      createdAt: createdAt ?? this.createdAt,
      simplifyDebts: simplifyDebts ?? this.simplifyDebts,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'currencyCode': currencyCode,
        'memberIds': memberIds,
        'createdAt': createdAt.toIso8601String(),
        'simplifyDebts': simplifyDebts,
      };

  factory ExpenseGroup.fromJson(Map<String, dynamic> json) => ExpenseGroup(
        id: json['id'] as String,
        name: json['name'] as String,
        type: GroupType.fromName(json['type'] as String?),
        currencyCode: (json['currencyCode'] as String?) ?? 'INR',
        memberIds: (json['memberIds'] as List<dynamic>).cast<String>(),
        createdAt: DateTime.parse(json['createdAt'] as String),
        simplifyDebts: (json['simplifyDebts'] as bool?) ?? true,
      );
}

class ExpenseShare {
  const ExpenseShare({
    required this.memberId,
    required this.amountMinor,
  });

  final String memberId;
  final int amountMinor;

  Map<String, dynamic> toJson() => {
        'memberId': memberId,
        'amountMinor': amountMinor,
      };

  factory ExpenseShare.fromJson(Map<String, dynamic> json) => ExpenseShare(
        memberId: json['memberId'] as String,
        amountMinor: json['amountMinor'] as int,
      );
}

class Expense {
  const Expense({
    required this.id,
    required this.groupId,
    required this.title,
    required this.amountMinor,
    required this.currencyCode,
    required this.category,
    required this.splitMode,
    required this.payers,
    required this.splits,
    required this.date,
    this.notes = '',
    this.recurrence = RecurrenceRule.none,
  });

  final String id;
  final String groupId;
  final String title;
  final int amountMinor;
  final String currencyCode;
  final ExpenseCategory category;
  final SplitMode splitMode;
  final List<ExpenseShare> payers;
  final List<ExpenseShare> splits;
  final DateTime date;
  final String notes;
  final RecurrenceRule recurrence;

  int paidByMember(String memberId) {
    var total = 0;
    for (final p in payers) {
      if (p.memberId == memberId) total += p.amountMinor;
    }
    return total;
  }

  int owedByMember(String memberId) {
    var total = 0;
    for (final s in splits) {
      if (s.memberId == memberId) total += s.amountMinor;
    }
    return total;
  }

  /// Positive means memberId is owed money on this expense; negative means owes.
  int netForMember(String memberId) => paidByMember(memberId) - owedByMember(memberId);

  Expense copyWith({
    String? id,
    String? groupId,
    String? title,
    int? amountMinor,
    String? currencyCode,
    ExpenseCategory? category,
    SplitMode? splitMode,
    List<ExpenseShare>? payers,
    List<ExpenseShare>? splits,
    DateTime? date,
    String? notes,
    RecurrenceRule? recurrence,
  }) {
    return Expense(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      title: title ?? this.title,
      amountMinor: amountMinor ?? this.amountMinor,
      currencyCode: currencyCode ?? this.currencyCode,
      category: category ?? this.category,
      splitMode: splitMode ?? this.splitMode,
      payers: payers ?? this.payers,
      splits: splits ?? this.splits,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      recurrence: recurrence ?? this.recurrence,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'groupId': groupId,
        'title': title,
        'amountMinor': amountMinor,
        'currencyCode': currencyCode,
        'category': category.name,
        'splitMode': splitMode.name,
        'payers': payers.map((e) => e.toJson()).toList(),
        'splits': splits.map((e) => e.toJson()).toList(),
        'date': date.toIso8601String(),
        'notes': notes,
        'recurrence': recurrence.name,
      };

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: json['id'] as String,
        groupId: json['groupId'] as String,
        title: json['title'] as String,
        amountMinor: json['amountMinor'] as int,
        currencyCode: (json['currencyCode'] as String?) ?? 'INR',
        category: ExpenseCategory.fromName(json['category'] as String?),
        splitMode: SplitMode.fromName(json['splitMode'] as String?),
        payers: (json['payers'] as List<dynamic>)
            .map((e) => ExpenseShare.fromJson(e as Map<String, dynamic>))
            .toList(),
        splits: (json['splits'] as List<dynamic>)
            .map((e) => ExpenseShare.fromJson(e as Map<String, dynamic>))
            .toList(),
        date: DateTime.parse(json['date'] as String),
        notes: (json['notes'] as String?) ?? '',
        recurrence: RecurrenceRule.fromName(json['recurrence'] as String?),
      );
}

class Settlement {
  const Settlement({
    required this.id,
    required this.groupId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountMinor,
    required this.currencyCode,
    required this.date,
    this.method = PaymentMethod.upi,
    this.notes = '',
  });

  final String id;
  final String groupId;
  final String fromMemberId;
  final String toMemberId;
  final int amountMinor;
  final String currencyCode;
  final DateTime date;
  final PaymentMethod method;
  final String notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'groupId': groupId,
        'fromMemberId': fromMemberId,
        'toMemberId': toMemberId,
        'amountMinor': amountMinor,
        'currencyCode': currencyCode,
        'date': date.toIso8601String(),
        'method': method.name,
        'notes': notes,
      };

  factory Settlement.fromJson(Map<String, dynamic> json) => Settlement(
        id: json['id'] as String,
        groupId: json['groupId'] as String,
        fromMemberId: json['fromMemberId'] as String,
        toMemberId: json['toMemberId'] as String,
        amountMinor: json['amountMinor'] as int,
        currencyCode: (json['currencyCode'] as String?) ?? 'INR',
        date: DateTime.parse(json['date'] as String),
        method: PaymentMethod.fromName(json['method'] as String?),
        notes: (json['notes'] as String?) ?? '',
      );
}

class DebtTransfer {
  const DebtTransfer({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountMinor,
    required this.currencyCode,
  });

  final String fromMemberId;
  final String toMemberId;
  final int amountMinor;
  final String currencyCode;
}

class LedgerSnapshot {
  const LedgerSnapshot({
    required this.members,
    required this.groups,
    required this.expenses,
    required this.settlements,
    this.defaultCurrencyCode = 'INR',
    this.themeModeName = 'system',
    this.simplifyByDefault = true,
  });

  final List<Member> members;
  final List<ExpenseGroup> groups;
  final List<Expense> expenses;
  final List<Settlement> settlements;
  final String defaultCurrencyCode;
  final String themeModeName;
  final bool simplifyByDefault;

  LedgerSnapshot copyWith({
    List<Member>? members,
    List<ExpenseGroup>? groups,
    List<Expense>? expenses,
    List<Settlement>? settlements,
    String? defaultCurrencyCode,
    String? themeModeName,
    bool? simplifyByDefault,
  }) {
    return LedgerSnapshot(
      members: members ?? this.members,
      groups: groups ?? this.groups,
      expenses: expenses ?? this.expenses,
      settlements: settlements ?? this.settlements,
      defaultCurrencyCode: defaultCurrencyCode ?? this.defaultCurrencyCode,
      themeModeName: themeModeName ?? this.themeModeName,
      simplifyByDefault: simplifyByDefault ?? this.simplifyByDefault,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'defaultCurrencyCode': defaultCurrencyCode,
        'themeModeName': themeModeName,
        'simplifyByDefault': simplifyByDefault,
        'members': members.map((e) => e.toJson()).toList(),
        'groups': groups.map((e) => e.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'settlements': settlements.map((e) => e.toJson()).toList(),
      };

  factory LedgerSnapshot.fromJson(Map<String, dynamic> json) => LedgerSnapshot(
        defaultCurrencyCode: (json['defaultCurrencyCode'] as String?) ?? 'INR',
        themeModeName: (json['themeModeName'] as String?) ?? 'system',
        simplifyByDefault: (json['simplifyByDefault'] as bool?) ?? true,
        members: (json['members'] as List<dynamic>)
            .map((e) => Member.fromJson(e as Map<String, dynamic>))
            .toList(),
        groups: (json['groups'] as List<dynamic>)
            .map((e) => ExpenseGroup.fromJson(e as Map<String, dynamic>))
            .toList(),
        expenses: (json['expenses'] as List<dynamic>)
            .map((e) => Expense.fromJson(e as Map<String, dynamic>))
            .toList(),
        settlements: (json['settlements'] as List<dynamic>)
            .map((e) => Settlement.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
