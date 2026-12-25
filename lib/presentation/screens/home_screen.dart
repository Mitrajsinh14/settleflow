import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../state/ledger_controller.dart';
import '../widgets/common_widgets.dart';
import 'add_expense_screen.dart';
import 'settle_up_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.onOpenGroups,
    required this.onOpenActivity,
  });

  final LedgerController controller;
  final VoidCallback onOpenGroups;
  final VoidCallback onOpenActivity;

  @override
  Widget build(BuildContext context) {
    final currencyCode = controller.defaultCurrencyCode;
    final summary = controller.overallSummary(currencyCode: currencyCode);
    final friends = controller.friendBalances(currencyCode: currencyCode);
    final recentExpenses = List.of(controller.expenses)
      ..sort((a, b) => b.date.compareTo(a.date));
    final ledger = context.ledger;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Top greeting row
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SettleFlow',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: context.colors.primary,
                          letterSpacing: 0.4,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Hi, ${controller.currentUser.name.split(' ').first}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
            AvatarBadge(member: controller.currentUser, radius: 20),
          ],
        ),
        const SizedBox(height: 18),

        // Hero Net Balance Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Overall balance ($currencyCode)',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: ledger.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_graph_rounded,
                            size: 13,
                            color: context.colors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            controller.simplifyByDefault ? 'Simplified' : 'Direct',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: context.colors.onSurface,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                MoneyText(
                  amountMinor: summary.net,
                  currencyCode: currencyCode,
                  showSign: true,
                  colorBySign: true,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  summary.net > 0
                      ? 'You are owed overall across ${controller.groups.length} groups'
                      : summary.net < 0
                          ? 'You owe overall across ${controller.groups.length} groups'
                          : 'You are completely settled up',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ledger.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'You are owed',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 2),
                            MoneyText(
                              amountMinor: summary.owedToMe,
                              currencyCode: currencyCode,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: ledger.positive,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 32, color: ledger.border),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'You owe',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 2),
                            MoneyText(
                              amountMinor: summary.iOwe,
                              currencyCode: currencyCode,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: ledger.negative,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AddExpenseScreen(controller: controller),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add Expense'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: controller.groups.isEmpty
                            ? null
                            : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => SettleUpScreen(controller: controller),
                                  ),
                                ),
                        icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                        label: const Text('Settle Up'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Friends Balances
        SectionHeader(
          title: 'Friends',
          actionLabel: 'Groups',
          onAction: onOpenGroups,
        ),
        const SizedBox(height: 10),
        if (friends.isEmpty)
          const EmptyStateCard(
            icon: Icons.people_outline_rounded,
            title: 'No friends yet',
            subtitle: 'Add members inside a group to start splitting bills.',
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: friends.length,
              separatorBuilder: (_, _) => const Divider(indent: 64),
              itemBuilder: (context, index) {
                final item = friends[index];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: AvatarBadge(member: item.member, radius: 19),
                  title: Text(
                    item.member.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
                  ),
                  subtitle: Text(
                    item.netMinor > 0
                        ? 'Owes you'
                        : item.netMinor < 0
                            ? 'You owe'
                            : 'Settled up',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: BalancePill(
                    netMinor: item.netMinor,
                    currencyCode: currencyCode,
                    compact: true,
                  ),
                  onTap: item.netMinor == 0
                      ? null
                      : () {
                          final match =
                              controller.largestTransferWithFriend(item.member.id);
                          if (match == null) return;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SettleUpScreen(
                                controller: controller,
                                initialGroupId: match.group.id,
                                initialFromMemberId: match.transfer.fromMemberId,
                                initialToMemberId: match.transfer.toMemberId,
                                initialAmountMinor: match.transfer.amountMinor,
                              ),
                            ),
                          );
                        },
                );
              },
            ),
          ),
        const SizedBox(height: 24),

        // Recent Activity
        SectionHeader(
          title: 'Recent expenses',
          actionLabel: 'See all',
          onAction: onOpenActivity,
        ),
        const SizedBox(height: 10),
        if (recentExpenses.isEmpty)
          EmptyStateCard(
            icon: Icons.receipt_long_outlined,
            title: 'No expenses recorded',
            subtitle: 'Tap Add Expense to record your first shared bill.',
            actionLabel: 'Add Expense',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AddExpenseScreen(controller: controller),
              ),
            ),
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recentExpenses.take(4).length,
              separatorBuilder: (_, _) => const Divider(indent: 68),
              itemBuilder: (context, index) {
                final expense = recentExpenses[index];
                final group = controller.groupById(expense.groupId);
                final myNet = expense.netForMember(controller.currentUser.id);
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  leading: CategoryIconBadge(category: expense.category),
                  title: Text(
                    expense.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${group?.name ?? 'Group'} · ${formatShortDate(expense.date)}',
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      MoneyText(
                        amountMinor: myNet,
                        currencyCode: expense.currencyCode,
                        showSign: true,
                        colorBySign: true,
                        trimZeroDecimals: true,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      MoneyText(
                        amountMinor: expense.amountMinor,
                        currencyCode: expense.currencyCode,
                        trimZeroDecimals: true,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AddExpenseScreen(
                        controller: controller,
                        existingExpense: expense,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
