import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';
import '../../domain/ledger_analytics.dart';
import '../../domain/models.dart';
import '../../state/ledger_controller.dart';
import '../widgets/common_widgets.dart';
import 'add_expense_screen.dart';
import 'settle_up_screen.dart';

class GroupDetailScreen extends StatefulWidget {
  const GroupDetailScreen({
    super.key,
    required this.controller,
    required this.groupId,
  });

  final LedgerController controller;
  final String groupId;

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  ExpenseCategory? _categoryFilter;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final group = widget.controller.groupById(widget.groupId);
        if (group == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Group not found.')),
          );
        }

        final myNet = widget.controller.myBalanceInGroup(group.id);
        final allExpenses = widget.controller.expensesForGroup(group.id);
        final filteredExpenses = _categoryFilter == null
            ? allExpenses
            : allExpenses.where((e) => e.category == _categoryFilter).toList();
        final balances = widget.controller.balancesForGroup(group.id);
        final transfers = widget.controller.transfersForGroup(group);
        final totalPaid = LedgerAnalytics.totalPaidByMember(
          expenses: allExpenses,
          groupId: group.id,
        );
        final totalGroupSpend =
            allExpenses.fold<int>(0, (sum, e) => sum + e.amountMinor);

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(group.name),
              actions: [
                IconButton(
                  tooltip: 'Add member',
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  onPressed: () => _showAddMemberDialog(context, group),
                ),
                IconButton(
                  tooltip: 'Export CSV',
                  icon: const Icon(Icons.download_rounded),
                  onPressed: () => _showCsvExport(context, group),
                ),
              ],
              bottom: const TabBar(
                tabs: [
                  Tab(text: 'Expenses'),
                  Tab(text: 'Balances'),
                  Tab(text: 'Totals'),
                ],
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AddExpenseScreen(
                    controller: widget.controller,
                    initialGroupId: group.id,
                  ),
                ),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Expense'),
            ),
            body: TabBarView(
              children: [
                // TAB 1: Expenses
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  children: [
                    _GroupSummaryBanner(
                      group: group,
                      myNet: myNet,
                      totalSpend: totalGroupSpend,
                      onSettle: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SettleUpScreen(
                            controller: widget.controller,
                            initialGroupId: group.id,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('All'),
                            selected: _categoryFilter == null,
                            onSelected: (_) => setState(() => _categoryFilter = null),
                          ),
                          const SizedBox(width: 8),
                          ...ExpenseCategory.values.map(
                            (cat) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(cat.label),
                                selected: _categoryFilter == cat,
                                onSelected: (_) => setState(() {
                                  _categoryFilter = _categoryFilter == cat ? null : cat;
                                }),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (filteredExpenses.isEmpty)
                      const EmptyStateCard(
                        icon: Icons.receipt_long_outlined,
                        title: 'No matching expenses',
                        subtitle: 'Add a new expense or clear the category filter.',
                      )
                    else
                      Card(
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredExpenses.length,
                          separatorBuilder: (_, _) => const Divider(indent: 68),
                          itemBuilder: (ctx, i) {
                            final e = filteredExpenses[i];
                            final payerLabel = e.payers.length == 1
                                ? '${widget.controller.memberName(e.payers.first.memberId, short: true)} paid'
                                : '${e.payers.length} payers';
                            final net = e.netForMember(widget.controller.currentUser.id);
                            return ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              leading: CategoryIconBadge(category: e.category),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      e.title,
                                      style: Theme.of(ctx)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontSize: 14),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (e.recurrence != RecurrenceRule.none)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 6),
                                      child: Icon(
                                        Icons.repeat_rounded,
                                        size: 14,
                                        color: ctx.ledger.inkMuted,
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Text(
                                '$payerLabel · ${formatShortDate(e.date)} · ${e.splitMode.label}',
                                style: Theme.of(ctx).textTheme.bodySmall,
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  MoneyText(
                                    amountMinor: net,
                                    currencyCode: e.currencyCode,
                                    showSign: true,
                                    colorBySign: true,
                                    trimZeroDecimals: true,
                                    style: Theme.of(ctx).textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  MoneyText(
                                    amountMinor: e.amountMinor,
                                    currencyCode: e.currencyCode,
                                    trimZeroDecimals: true,
                                    style: Theme.of(ctx).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                              onTap: () => Navigator.of(ctx).push(
                                MaterialPageRoute(
                                  builder: (_) => AddExpenseScreen(
                                    controller: widget.controller,
                                    existingExpense: e,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),

                // TAB 2: Balances & Debt Simplification
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  children: [
                    Card(
                      child: SwitchListTile(
                        title: const Text('Simplify group debts'),
                        subtitle: const Text(
                          'Minimize total payments using net balance optimization',
                        ),
                        value: group.simplifyDebts,
                        onChanged: (v) =>
                            widget.controller.toggleGroupSimplify(group.id, v),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      group.simplifyDebts ? 'Suggested repayments' : 'Direct balances',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (transfers.isEmpty)
                      const EmptyStateCard(
                        icon: Icons.check_circle_outline_rounded,
                        title: 'All settled up',
                        subtitle: 'Everyone in this group has a zero balance.',
                      )
                    else
                      Card(
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: transfers.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (ctx, i) {
                            final t = transfers[i];
                            final from = widget.controller.memberById(t.fromMemberId);
                            final to = widget.controller.memberById(t.toMemberId);
                            return ListTile(
                              leading: from != null ? AvatarBadge(member: from, radius: 18) : null,
                              title: Text(
                                '${from?.shortName ?? 'Member'} pays ${to?.shortName ?? 'Member'}',
                                style: Theme.of(ctx).textTheme.titleSmall,
                              ),
                              subtitle: MoneyText(
                                amountMinor: t.amountMinor,
                                currencyCode: t.currencyCode,
                                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                                      color: ctx.ledger.negative,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              trailing: FilledButton.tonal(
                                onPressed: () => Navigator.of(ctx).push(
                                  MaterialPageRoute(
                                    builder: (_) => SettleUpScreen(
                                      controller: widget.controller,
                                      initialGroupId: group.id,
                                      initialFromMemberId: t.fromMemberId,
                                      initialToMemberId: t.toMemberId,
                                      initialAmountMinor: t.amountMinor,
                                    ),
                                  ),
                                ),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 36),
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                ),
                                child: const Text('Settle'),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 18),
                    Text('Member net positions', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: group.memberIds.length,
                        separatorBuilder: (_, _) => const Divider(indent: 64),
                        itemBuilder: (ctx, i) {
                          final member = widget.controller.memberById(group.memberIds[i]);
                          if (member == null) return const SizedBox.shrink();
                          final net = balances[member.id] ?? 0;
                          return ListTile(
                            leading: AvatarBadge(member: member, radius: 18),
                            title: Text(
                              member.isCurrentUser ? '${member.name} (You)' : member.name,
                              style: Theme.of(ctx).textTheme.titleSmall,
                            ),
                            trailing: BalancePill(
                              netMinor: net,
                              currencyCode: group.currencyCode,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                // TAB 3: Totals
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total group spending',
                                style: Theme.of(context).textTheme.labelMedium),
                            const SizedBox(height: 6),
                            MoneyText(
                              amountMinor: totalGroupSpend,
                              currencyCode: group.currencyCode,
                              style: Theme.of(context).textTheme.displaySmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Across ${allExpenses.length} expenses',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Paid by member', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: group.memberIds.map((id) {
                            final m = widget.controller.memberById(id);
                            if (m == null) return const SizedBox.shrink();
                            final paid = totalPaid[id] ?? 0;
                            final ratio =
                                totalGroupSpend == 0 ? 0.0 : paid / totalGroupSpend;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      AvatarBadge(member: m, radius: 14),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          m.shortName,
                                          style: Theme.of(context).textTheme.titleSmall,
                                        ),
                                      ),
                                      MoneyText(
                                        amountMinor: paid,
                                        currencyCode: group.currencyCode,
                                        trimZeroDecimals: true,
                                        style: Theme.of(context).textTheme.titleSmall,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 6,
                                      backgroundColor: context.ledger.surfaceAlt,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAddMemberDialog(BuildContext context, ExpenseGroup group) async {
    final nameCtrl = TextEditingController();
    final existingOutside = widget.controller.members
        .where((m) => !group.memberIds.contains(m.id))
        .toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add member to ${group.name}',
                style: Theme.of(ctx).textTheme.titleLarge),
            if (existingOutside.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Existing contacts', style: Theme.of(ctx).textTheme.labelMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: existingOutside.map((m) {
                  return ActionChip(
                    avatar: AvatarBadge(member: m, radius: 11),
                    label: Text(m.name),
                    onPressed: () async {
                      await widget.controller.addMemberToGroup(group.id, m.id);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Divider(),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'New person name',
                hintText: 'e.g., Siddharth Rao',
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final m = await widget.controller.addMember(name: nameCtrl.text.trim());
                  await widget.controller.addMemberToGroup(group.id, m.id);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Add to Group'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCsvExport(BuildContext context, ExpenseGroup group) {
    final csv = widget.controller.exportGroupCsv(group);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${group.name} CSV'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              csv,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: csv));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('CSV copied to clipboard')),
              );
            },
            child: const Text('Copy CSV'),
          ),
        ],
      ),
    );
  }
}

class _GroupSummaryBanner extends StatelessWidget {
  const _GroupSummaryBanner({
    required this.group,
    required this.myNet,
    required this.totalSpend,
    required this.onSettle,
  });

  final ExpenseGroup group;
  final int myNet;
  final int totalSpend;
  final VoidCallback onSettle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your balance', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 2),
                  MoneyText(
                    amountMinor: myNet,
                    currencyCode: group.currencyCode,
                    showSign: true,
                    colorBySign: true,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Group spend', style: Theme.of(context).textTheme.bodySmall),
                MoneyText(
                  amountMinor: totalSpend,
                  currencyCode: group.currencyCode,
                  trimZeroDecimals: true,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: onSettle,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text('Settle'),
            ),
          ],
        ),
      ),
    );
  }
}
