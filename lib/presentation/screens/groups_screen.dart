import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/currency.dart';
import '../../domain/models.dart';
import '../../state/ledger_controller.dart';
import '../widgets/common_widgets.dart';
import 'group_detail_screen.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({
    super.key,
    required this.controller,
  });

  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    final groups = controller.groups;
    final ledger = context.ledger;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Groups', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 2),
                  Text(
                    '${groups.length} active shared ledgers',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _showCreateGroupSheet(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (groups.isEmpty)
          EmptyStateCard(
            icon: Icons.groups_outlined,
            title: 'Create your first group',
            subtitle: 'Organize trips, flatmates, couples, or regular dinners.',
            actionLabel: 'Create Group',
            onAction: () => _showCreateGroupSheet(context),
          )
        else
          ...groups.map((group) {
            final myNet = controller.myBalanceInGroup(group.id);
            final expenses = controller.expensesForGroup(group.id);
            final totalSpend = expenses.fold<int>(0, (sum, e) => sum + e.amountMinor);
            final members = controller.membersInGroup(group);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GroupDetailScreen(
                        controller: controller,
                        groupId: group.id,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: context.colors.primaryContainer,
                                borderRadius: BorderRadius.circular(AppRadii.md),
                              ),
                              child: Icon(
                                group.type.icon,
                                color: context.colors.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    group.name,
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${group.type.label} · ${members.length} members · ${group.currencyCode}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            BalancePill(
                              netMinor: myNet,
                              currencyCode: group.currencyCode,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            // Overlapping member avatars
                            SizedBox(
                              height: 28,
                              width: (members.take(5).length * 20.0) + 12,
                              child: Stack(
                                children: [
                                  for (var i = 0; i < members.take(5).length; i++)
                                    Positioned(
                                      left: i * 19.0,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Theme.of(context).cardColor,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: AvatarBadge(
                                          member: members[i],
                                          radius: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Total ',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: ledger.inkMuted,
                                  ),
                            ),
                            MoneyText(
                              amountMinor: totalSpend,
                              currencyCode: group.currencyCode,
                              trimZeroDecimals: true,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: ledger.inkMuted,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _showCreateGroupSheet(BuildContext context) async {
    final nameCtrl = TextEditingController();
    var selectedType = GroupType.trip;
    var selectedCurrency = controller.defaultCurrencyCode;
    final selectedMemberIds = <String>{controller.currentUser.id};
    String? errorText;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('New Group', style: Theme.of(ctx).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Group name',
                        hintText: 'e.g., Ladakh Roadtrip, Flat 12B',
                        errorText: errorText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('Type', style: Theme.of(ctx).textTheme.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: GroupType.values.map((t) {
                        final selected = t == selectedType;
                        return ChoiceChip(
                          label: Text(t.label),
                          avatar: Icon(t.icon, size: 16),
                          selected: selected,
                          onSelected: (_) => setState(() => selectedType = t),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCurrency,
                      decoration: const InputDecoration(labelText: 'Currency'),
                      items: Currencies.all
                          .map((c) => DropdownMenuItem(
                                value: c.code,
                                child: Text('${c.code} · ${c.name} (${c.symbol})'),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => selectedCurrency = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    Text('Members', style: Theme.of(ctx).textTheme.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: controller.members.map((m) {
                        final locked = m.id == controller.currentUser.id;
                        final checked = selectedMemberIds.contains(m.id);
                        return FilterChip(
                          label: Text(m.shortName),
                          selected: checked,
                          onSelected: locked
                              ? null
                              : (val) => setState(() {
                                    if (val) {
                                      selectedMemberIds.add(m.id);
                                    } else {
                                      selectedMemberIds.remove(m.id);
                                    }
                                  }),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          if (nameCtrl.text.trim().isEmpty) {
                            setState(() => errorText = 'Enter a group name.');
                            return;
                          }
                          await controller.addGroup(
                            name: nameCtrl.text.trim(),
                            type: selectedType,
                            currencyCode: selectedCurrency,
                            memberIds: selectedMemberIds.toList(),
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        child: const Text('Create Group'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
