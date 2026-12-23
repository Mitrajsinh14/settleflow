import '../domain/models.dart';
import '../domain/split_calculator.dart';

abstract final class SeedData {
  static const currentUserId = 'm_you';

  static LedgerSnapshot create({DateTime? now}) {
    final ref = now ?? DateTime.now();

    final members = [
      const Member(
        id: 'm_you',
        name: 'Aarav Mehta',
        email: 'aarav@example.com',
        phone: '+91 98201 11223',
        colorIndex: 0,
        isCurrentUser: true,
      ),
      const Member(
        id: 'm_priya',
        name: 'Priya Nair',
        email: 'priya@example.com',
        phone: '+91 98201 22334',
        colorIndex: 1,
      ),
      const Member(
        id: 'm_rohan',
        name: 'Rohan Kulkarni',
        email: 'rohan@example.com',
        phone: '+91 98201 33445',
        colorIndex: 2,
      ),
      const Member(
        id: 'm_ananya',
        name: 'Ananya Verma',
        email: 'ananya@example.com',
        phone: '+91 98201 44556',
        colorIndex: 3,
      ),
      const Member(
        id: 'm_kabir',
        name: 'Kabir Sharma',
        email: 'kabir@example.com',
        phone: '+91 98201 55667',
        colorIndex: 4,
      ),
    ];

    final groups = [
      ExpenseGroup(
        id: 'g_goa',
        name: 'Goa Weekend',
        type: GroupType.trip,
        currencyCode: 'INR',
        memberIds: const ['m_you', 'm_priya', 'm_rohan', 'm_ananya'],
        createdAt: DateTime(ref.year, ref.month - 2, 4),
        simplifyDebts: true,
      ),
      ExpenseGroup(
        id: 'g_flat',
        name: 'Flat 402',
        type: GroupType.home,
        currencyCode: 'INR',
        memberIds: const ['m_you', 'm_rohan', 'm_kabir'],
        createdAt: DateTime(ref.year, ref.month - 5, 1),
        simplifyDebts: true,
      ),
      ExpenseGroup(
        id: 'g_dinners',
        name: 'Friday Dinners',
        type: GroupType.friends,
        currencyCode: 'INR',
        memberIds: const ['m_you', 'm_priya', 'm_ananya', 'm_kabir'],
        createdAt: DateTime(ref.year, ref.month - 3, 12),
        simplifyDebts: true,
      ),
    ];

    DateTime daysAgo(int d) => DateTime(ref.year, ref.month, ref.day - d, 19, 30);

    final expenses = [
      Expense(
        id: 'e_1',
        groupId: 'g_goa',
        title: 'Airbnb Villa Booking',
        amountMinor: 1640000, // ₹16,400.00
        currencyCode: 'INR',
        category: ExpenseCategory.stay,
        splitMode: SplitMode.equal,
        payers: const [ExpenseShare(memberId: 'm_you', amountMinor: 1640000)],
        splits: SplitCalculator.equal(
          totalMinor: 1640000,
          memberIds: const ['m_you', 'm_priya', 'm_rohan', 'm_ananya'],
        ),
        date: daysAgo(12),
        notes: '3-bedroom villa near Anjuna, 2 nights',
      ),
      Expense(
        id: 'e_2',
        groupId: 'g_goa',
        title: 'Scooters & Fuel',
        amountMinor: 320000,
        currencyCode: 'INR',
        category: ExpenseCategory.transport,
        splitMode: SplitMode.equal,
        payers: const [ExpenseShare(memberId: 'm_rohan', amountMinor: 320000)],
        splits: SplitCalculator.equal(
          totalMinor: 320000,
          memberIds: const ['m_you', 'm_priya', 'm_rohan', 'm_ananya'],
        ),
        date: daysAgo(11),
      ),
      Expense(
        id: 'e_3',
        groupId: 'g_goa',
        title: 'Thalassa Sunset Dinner',
        amountMinor: 585000,
        currencyCode: 'INR',
        category: ExpenseCategory.food,
        splitMode: SplitMode.equal,
        payers: const [
          ExpenseShare(memberId: 'm_priya', amountMinor: 400000),
          ExpenseShare(memberId: 'm_ananya', amountMinor: 185000),
        ],
        splits: SplitCalculator.equal(
          totalMinor: 585000,
          memberIds: const ['m_you', 'm_priya', 'm_rohan', 'm_ananya'],
        ),
        date: daysAgo(10),
        notes: 'Multi-payer split at table',
      ),
      Expense(
        id: 'e_4',
        groupId: 'g_flat',
        title: 'Monthly Rent',
        amountMinor: 4500000,
        currencyCode: 'INR',
        category: ExpenseCategory.stay,
        splitMode: SplitMode.shares,
        payers: const [ExpenseShare(memberId: 'm_you', amountMinor: 4500000)],
        splits: SplitCalculator.byShares(
          totalMinor: 4500000,
          sharesByMember: const {'m_you': 2, 'm_rohan': 1, 'm_kabir': 1},
        ),
        date: daysAgo(6),
        recurrence: RecurrenceRule.monthly,
        notes: 'Master bedroom share 2:1:1',
      ),
      Expense(
        id: 'e_5',
        groupId: 'g_flat',
        title: 'Electricity & Wi-Fi',
        amountMinor: 428500,
        currencyCode: 'INR',
        category: ExpenseCategory.utilities,
        splitMode: SplitMode.equal,
        payers: const [ExpenseShare(memberId: 'm_kabir', amountMinor: 428500)],
        splits: SplitCalculator.equal(
          totalMinor: 428500,
          memberIds: const ['m_you', 'm_rohan', 'm_kabir'],
        ),
        date: daysAgo(4),
        recurrence: RecurrenceRule.monthly,
      ),
      Expense(
        id: 'e_6',
        groupId: 'g_flat',
        title: 'Zepto Groceries & Pantry',
        amountMinor: 214000,
        currencyCode: 'INR',
        category: ExpenseCategory.groceries,
        splitMode: SplitMode.equal,
        payers: const [ExpenseShare(memberId: 'm_rohan', amountMinor: 214000)],
        splits: SplitCalculator.equal(
          totalMinor: 214000,
          memberIds: const ['m_you', 'm_rohan', 'm_kabir'],
        ),
        date: daysAgo(2),
      ),
      Expense(
        id: 'e_7',
        groupId: 'g_dinners',
        title: 'Bombay Canteen Supper',
        amountMinor: 482000,
        currencyCode: 'INR',
        category: ExpenseCategory.food,
        splitMode: SplitMode.percentage,
        payers: const [ExpenseShare(memberId: 'm_ananya', amountMinor: 482000)],
        splits: SplitCalculator.byPercentages(
          totalMinor: 482000,
          percentsByMember: const {
            'm_you': 30,
            'm_priya': 25,
            'm_ananya': 25,
            'm_kabir': 20,
          },
        ),
        date: daysAgo(1),
      ),
      // Historical entries for monthly analytics chart
      Expense(
        id: 'e_h1',
        groupId: 'g_flat',
        title: 'Electricity & Wi-Fi',
        amountMinor: 392000,
        currencyCode: 'INR',
        category: ExpenseCategory.utilities,
        splitMode: SplitMode.equal,
        payers: const [ExpenseShare(memberId: 'm_kabir', amountMinor: 392000)],
        splits: SplitCalculator.equal(
          totalMinor: 392000,
          memberIds: const ['m_you', 'm_rohan', 'm_kabir'],
        ),
        date: DateTime(ref.year, ref.month - 1, 14),
      ),
      Expense(
        id: 'e_h2',
        groupId: 'g_dinners',
        title: 'Concert Tickets',
        amountMinor: 640000,
        currencyCode: 'INR',
        category: ExpenseCategory.entertainment,
        splitMode: SplitMode.equal,
        payers: const [ExpenseShare(memberId: 'm_you', amountMinor: 640000)],
        splits: SplitCalculator.equal(
          totalMinor: 640000,
          memberIds: const ['m_you', 'm_priya', 'm_ananya', 'm_kabir'],
        ),
        date: DateTime(ref.year, ref.month - 2, 20),
      ),
      Expense(
        id: 'e_h3',
        groupId: 'g_flat',
        title: 'Kitchen Supplies',
        amountMinor: 315000,
        currencyCode: 'INR',
        category: ExpenseCategory.shopping,
        splitMode: SplitMode.equal,
        payers: const [ExpenseShare(memberId: 'm_rohan', amountMinor: 315000)],
        splits: SplitCalculator.equal(
          totalMinor: 315000,
          memberIds: const ['m_you', 'm_rohan', 'm_kabir'],
        ),
        date: DateTime(ref.year, ref.month - 3, 9),
      ),
      Expense(
        id: 'e_h4',
        groupId: 'g_dinners',
        title: 'Burma Burma Lunch',
        amountMinor: 365000,
        currencyCode: 'INR',
        category: ExpenseCategory.food,
        splitMode: SplitMode.equal,
        payers: const [ExpenseShare(memberId: 'm_priya', amountMinor: 365000)],
        splits: SplitCalculator.equal(
          totalMinor: 365000,
          memberIds: const ['m_you', 'm_priya', 'm_ananya', 'm_kabir'],
        ),
        date: DateTime(ref.year, ref.month - 4, 18),
      ),
    ];

    final settlements = [
      Settlement(
        id: 's_1',
        groupId: 'g_goa',
        fromMemberId: 'm_ananya',
        toMemberId: 'm_you',
        amountMinor: 250000,
        currencyCode: 'INR',
        date: daysAgo(5),
        method: PaymentMethod.upi,
        notes: 'Partial Goa villa transfer',
      ),
      Settlement(
        id: 's_2',
        groupId: 'g_flat',
        fromMemberId: 'm_rohan',
        toMemberId: 'm_you',
        amountMinor: 500000,
        currencyCode: 'INR',
        date: daysAgo(3),
        method: PaymentMethod.bankTransfer,
      ),
    ];

    return LedgerSnapshot(
      members: members,
      groups: groups,
      expenses: expenses,
      settlements: settlements,
      defaultCurrencyCode: 'INR',
      themeModeName: 'system',
      simplifyByDefault: true,
    );
  }
}
