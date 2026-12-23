import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../domain/models.dart';
import '../../state/ledger_controller.dart';
import '../widgets/common_widgets.dart';
import 'add_expense_screen.dart';

enum _ActivityFilter { all, expenses, settlements }

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({
    super.key,
    required this.controller,
  });

  final LedgerController controller;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final _searchCtrl = TextEditingController();
  _ActivityFilter _filter = _ActivityFilter.all;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final items = <({DateTime date, Expense? expense, Settlement? settlement})>[];

    if (_filter != _ActivityFilter.settlements) {
      for (final e in widget.controller.expenses) {
        final groupName = widget.controller.groupById(e.groupId)?.name ?? '';
        if (query.isNotEmpty &&
            !e.title.toLowerCase().contains(query) &&
            !e.category.label.toLowerCase().contains(query) &&
            !groupName.toLowerCase().contains(query)) {
          continue;
        }
        items.add((date: e.date, expense: e, settlement: null));
      }
    }

    if (_filter != _ActivityFilter.expenses) {
      for (final s in widget.controller.settlements) {
        final fromName = widget.controller.memberName(s.fromMemberId);
        final toName = widget.controller.memberName(s.toMemberId);
        final groupName = widget.controller.groupById(s.groupId)?.name ?? '';
        if (query.isNotEmpty &&
            !fromName.toLowerCase().contains(query) &&
            !toName.toLowerCase().contains(query) &&
            !groupName.toLowerCase().contains(query)) {
          continue;
        }
        items.add((date: s.date, expense: null, settlement: s));
      }
    }

    items.sort((a, b) => b.date.compareTo(a.date));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Text('Activity', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search expenses, groups, or people',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchCtrl.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {});
                    },
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _filter == _ActivityFilter.all,
              onSelected: (_) => setState(() => _filter = _ActivityFilter.all),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Expenses'),
              selected: _filter == _ActivityFilter.expenses,
              onSelected: (_) => setState(() => _filter = _ActivityFilter.expenses),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Settlements'),
              selected: _filter == _ActivityFilter.settlements,
              onSelected: (_) => setState(() => _filter = _ActivityFilter.settlements),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          const EmptyStateCard(
            icon: Icons.history_rounded,
            title: 'No matching activity',
            subtitle: 'Try adjusting your search or filter.',
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(indent: 68),
              itemBuilder: (ctx, i) {
                final entry = items[i];
                if (entry.expense != null) {
                  final e = entry.expense!;
                  final group = widget.controller.groupById(e.groupId);
                  final myNet = e.netForMember(widget.controller.currentUser.id);
                  return Dismissible(
                    key: ValueKey(e.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: ctx.ledger.negative,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                    ),
                    onDismissed: (_) async {
                      await widget.controller.deleteExpense(e.id);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text('Deleted "${e.title}"'),
                            action: SnackBarAction(
                              label: 'Undo',
                              onPressed: widget.controller.undoLastDelete,
                            ),
                          ),
                        );
                      }
                    },
                    child: ListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      leading: CategoryIconBadge(category: e.category),
                      title: Text(
                        e.title,
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontSize: 14),
                      ),
                      subtitle: Text(
                        '${group?.name ?? 'Group'} · ${formatShortDate(e.date)}',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          MoneyText(
                            amountMinor: myNet,
                            currencyCode: e.currencyCode,
                            showSign: true,
                            colorBySign: true,
                            trimZeroDecimals: true,
                            style: Theme.of(ctx).textTheme.titleSmall,
                          ),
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
                    ),
                  );
                }

                final s = entry.settlement!;
                final from = widget.controller.memberName(s.fromMemberId, short: true);
                final to = widget.controller.memberName(s.toMemberId, short: true);
                final group = widget.controller.groupById(s.groupId);
                return Dismissible(
                  key: ValueKey(s.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: ctx.ledger.negative,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                  ),
                  onDismissed: (_) async {
                    await widget.controller.deleteSettlement(s.id);
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: const Text('Settlement deleted'),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: widget.controller.undoLastDelete,
                          ),
                        ),
                      );
                    }
                  },
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: ctx.ledger.positiveSoft,
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        color: ctx.ledger.positive,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      '$from paid $to',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontSize: 14),
                    ),
                    subtitle: Text(
                      '${group?.name ?? 'Group'} · ${s.method.label} · ${formatShortDate(s.date)}',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    trailing: MoneyText(
                      amountMinor: s.amountMinor,
                      currencyCode: s.currencyCode,
                      trimZeroDecimals: true,
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                            color: ctx.ledger.positive,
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
