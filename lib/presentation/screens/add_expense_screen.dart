import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/currency.dart';
import '../../core/id_generator.dart';
import '../../domain/models.dart';
import '../../domain/split_calculator.dart';
import '../../state/ledger_controller.dart';
import '../widgets/common_widgets.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({
    super.key,
    required this.controller,
    this.initialGroupId,
    this.existingExpense,
  });

  final LedgerController controller;
  final String? initialGroupId;
  final Expense? existingExpense;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  late String _groupId;
  ExpenseCategory _category = ExpenseCategory.food;
  SplitMode _splitMode = SplitMode.equal;
  RecurrenceRule _recurrence = RecurrenceRule.none;
  DateTime _date = DateTime.now();

  bool _multiPayer = false;
  late String _singlePayerId;
  final Map<String, TextEditingController> _payerCtrls = {};

  final Set<String> _equalParticipants = {};
  final Map<String, TextEditingController> _exactCtrls = {};
  final Map<String, TextEditingController> _percentCtrls = {};
  final Map<String, TextEditingController> _shareCtrls = {};

  String? _errorMessage;

  ExpenseGroup? get _group => widget.controller.groupById(_groupId);
  CurrencyConfig get _currency =>
      Currencies.byCode(_group?.currencyCode ?? widget.controller.defaultCurrencyCode);

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExpense;
    _groupId = existing?.groupId ??
        widget.initialGroupId ??
        (widget.controller.groups.isNotEmpty ? widget.controller.groups.first.id : '');
    _singlePayerId = widget.controller.currentUser.id;

    if (existing != null) {
      _titleCtrl.text = existing.title;
      _amountCtrl.text = Currencies.byCode(existing.currencyCode)
          .formatPlain(existing.amountMinor);
      _notesCtrl.text = existing.notes;
      _category = existing.category;
      _splitMode = existing.splitMode;
      _recurrence = existing.recurrence;
      _date = existing.date;
      if (existing.payers.length > 1) {
        _multiPayer = true;
      } else if (existing.payers.isNotEmpty) {
        _singlePayerId = existing.payers.first.memberId;
      }
    }

    _syncMemberControllers(prefillFromExisting: existing);
    _amountCtrl.addListener(_onAmountChanged);
  }

  void _onAmountChanged() {
    if (mounted) setState(() => _errorMessage = null);
  }

  void _syncMemberControllers({Expense? prefillFromExisting}) {
    final group = _group;
    if (group == null) return;

    final memberIds = group.memberIds;
    if (_equalParticipants.isEmpty) {
      if (prefillFromExisting != null && prefillFromExisting.splitMode == SplitMode.equal) {
        _equalParticipants.addAll(
          prefillFromExisting.splits.where((s) => s.amountMinor > 0).map((s) => s.memberId),
        );
      } else {
        _equalParticipants.addAll(memberIds);
      }
    }

    for (final id in memberIds) {
      _payerCtrls.putIfAbsent(id, () {
        final existingPaid = prefillFromExisting?.paidByMember(id) ?? 0;
        return TextEditingController(
          text: existingPaid > 0 ? _currency.formatPlain(existingPaid) : '',
        );
      });
      _exactCtrls.putIfAbsent(id, () {
        final existingOwed = prefillFromExisting?.owedByMember(id) ?? 0;
        return TextEditingController(
          text: prefillFromExisting?.splitMode == SplitMode.exact && existingOwed > 0
              ? _currency.formatPlain(existingOwed)
              : '',
        );
      });
      _percentCtrls.putIfAbsent(id, () {
        if (prefillFromExisting?.splitMode == SplitMode.percentage &&
            prefillFromExisting!.amountMinor > 0) {
          final pct = (prefillFromExisting.owedByMember(id) / prefillFromExisting.amountMinor) * 100;
          return TextEditingController(text: pct.toStringAsFixed(0));
        }
        final equalPct = (100 / memberIds.length).toStringAsFixed(1);
        return TextEditingController(text: equalPct);
      });
      _shareCtrls.putIfAbsent(id, () => TextEditingController(text: '1'));
    }

    if (!memberIds.contains(_singlePayerId) && memberIds.isNotEmpty) {
      _singlePayerId = memberIds.first;
    }
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onAmountChanged);
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    for (final c in _payerCtrls.values) {
      c.dispose();
    }
    for (final c in _exactCtrls.values) {
      c.dispose();
    }
    for (final c in _percentCtrls.values) {
      c.dispose();
    }
    for (final c in _shareCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  int? get _parsedTotalMinor => _currency.parseToMinor(_amountCtrl.text);

  @override
  Widget build(BuildContext context) {
    final group = _group;
    final members = group != null ? widget.controller.membersInGroup(group) : <Member>[];
    final isEditing = widget.existingExpense != null;
    final totalMinor = _parsedTotalMinor ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Expense' : 'Add Expense'),
        actions: [
          if (isEditing)
            IconButton(
              tooltip: 'Delete expense',
              icon: Icon(Icons.delete_outline_rounded, color: context.ledger.negative),
              onPressed: () async {
                final deletedId = widget.existingExpense!.id;
                await widget.controller.deleteExpense(deletedId);
                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Expense deleted'),
                      action: SnackBarAction(
                        label: 'Undo',
                        onPressed: widget.controller.undoLastDelete,
                      ),
                    ),
                  );
                }
              },
            ),
        ],
      ),
      body: group == null
          ? const Center(child: Text('Create a group first before adding expenses.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.ledger.negativeSoft,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded,
                            color: context.ledger.negative, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: context.ledger.negative,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Amount & Title Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Amount (${_currency.code})',
                            style: Theme.of(context).textTheme.labelMedium),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _amountCtrl,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                          decoration: InputDecoration(
                            prefixText: '${_currency.symbol} ',
                            prefixStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: context.ledger.inkMuted,
                                ),
                            hintText: '0.00',
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        const Divider(height: 24),
                        TextField(
                          controller: _titleCtrl,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            hintText: 'e.g., Dinner at Toit, Uber to airport',
                            prefixIcon: Icon(Icons.edit_note_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _groupId,
                          decoration: const InputDecoration(
                            labelText: 'Group',
                            prefixIcon: Icon(Icons.groups_rounded),
                          ),
                          items: widget.controller.groups
                              .map((g) => DropdownMenuItem(
                                    value: g.id,
                                    child: Text('${g.name} (${g.currencyCode})'),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _groupId = value;
                              _equalParticipants.clear();
                              _syncMemberControllers();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Category, Date, Recurrence
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Category', style: Theme.of(context).textTheme.labelMedium),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: ExpenseCategory.values.map((cat) {
                            final selected = cat == _category;
                            return ChoiceChip(
                              label: Text(cat.label),
                              avatar: Icon(cat.icon, size: 16, color: cat.color),
                              selected: selected,
                              onSelected: (_) => setState(() => _category = cat),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: _date,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                  );
                                  if (picked != null) setState(() => _date = picked);
                                },
                                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                                label: Text(formatShortDate(_date)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<RecurrenceRule>(
                                initialValue: _recurrence,
                                decoration: const InputDecoration(
                                  contentPadding:
                                      EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                ),
                                items: RecurrenceRule.values
                                    .map((r) => DropdownMenuItem(
                                          value: r,
                                          child: Text(r.label, style: const TextStyle(fontSize: 13)),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _recurrence = v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Paid By (Single or Multi-Payer)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('Paid by', style: Theme.of(context).textTheme.titleMedium),
                            const Spacer(),
                            Text('Multiple', style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(width: 6),
                            Switch(
                              value: _multiPayer,
                              onChanged: (v) => setState(() => _multiPayer = v),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (!_multiPayer)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: members.map((m) {
                              return ChoiceChip(
                                avatar: AvatarBadge(member: m, radius: 11),
                                label: Text(m.shortName),
                                selected: _singlePayerId == m.id,
                                onSelected: (_) => setState(() => _singlePayerId = m.id),
                              );
                            }).toList(),
                          )
                        else
                          Column(
                            children: members.map((m) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    AvatarBadge(member: m, radius: 15),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(m.name)),
                                    SizedBox(
                                      width: 110,
                                      child: TextField(
                                        controller: _payerCtrls[m.id],
                                        keyboardType: const TextInputType.numberWithOptions(
                                            decimal: true),
                                        textAlign: TextAlign.right,
                                        onChanged: (_) => setState(() {}),
                                        decoration: InputDecoration(
                                          prefixText: _currency.symbol,
                                          hintText: '0.00',
                                          contentPadding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 10),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Split Mode Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Split method', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 10),
                        SegmentedButton<SplitMode>(
                          segments: SplitMode.values
                              .map((m) => ButtonSegment(value: m, label: Text(m.label)))
                              .toList(),
                          selected: {_splitMode},
                          showSelectedIcon: false,
                          onSelectionChanged: (set) {
                            setState(() {
                              _splitMode = set.first;
                              _errorMessage = null;
                            });
                          },
                        ),
                        const SizedBox(height: 14),
                        ..._buildSplitRows(members, totalMinor),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Notes
                TextField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'Bill number, booking link, or memo',
                  ),
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _saveExpense,
                    child: Text(isEditing ? 'Update Expense' : 'Save Expense'),
                  ),
                ),
              ],
            ),
    );
  }

  List<Widget> _buildSplitRows(List<Member> members, int totalMinor) {
    switch (_splitMode) {
      case SplitMode.equal:
        final preview = SplitCalculator.equal(
          totalMinor: totalMinor,
          memberIds: _equalParticipants.toList(),
        );
        final byId = {for (final s in preview) s.memberId: s.amountMinor};
        return members.map((m) {
          final included = _equalParticipants.contains(m.id);
          return CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: included,
            onChanged: (checked) {
              setState(() {
                if (checked == true) {
                  _equalParticipants.add(m.id);
                } else {
                  _equalParticipants.remove(m.id);
                }
              });
            },
            secondary: AvatarBadge(member: m, radius: 15),
            title: Text(m.name, style: Theme.of(context).textTheme.bodyLarge),
            subtitle: included
                ? MoneyText(
                    amountMinor: byId[m.id] ?? 0,
                    currencyCode: _currency.code,
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                : const Text('Not included'),
          );
        }).toList();

      case SplitMode.exact:
        var entered = 0;
        for (final m in members) {
          entered += _currency.parseToMinor(_exactCtrls[m.id]?.text ?? '') ?? 0;
        }
        final remaining = totalMinor - entered;
        return [
          ...members.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    AvatarBadge(member: m, radius: 15),
                    const SizedBox(width: 10),
                    Expanded(child: Text(m.name)),
                    SizedBox(
                      width: 110,
                      child: TextField(
                        controller: _exactCtrls[m.id],
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.right,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          prefixText: _currency.symbol,
                          hintText: '0.00',
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              )),
          const Divider(),
          Row(
            children: [
              Text('Remaining', style: Theme.of(context).textTheme.labelMedium),
              const Spacer(),
              MoneyText(
                amountMinor: remaining,
                currencyCode: _currency.code,
                colorBySign: remaining != 0,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
          ),
        ];

      case SplitMode.percentage:
        var pctSum = 0.0;
        for (final m in members) {
          pctSum += double.tryParse(_percentCtrls[m.id]?.text.trim() ?? '') ?? 0;
        }
        return [
          ...members.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    AvatarBadge(member: m, radius: 15),
                    const SizedBox(width: 10),
                    Expanded(child: Text(m.name)),
                    SizedBox(
                      width: 95,
                      child: TextField(
                        controller: _percentCtrls[m.id],
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.right,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          suffixText: '%',
                          hintText: '0',
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              )),
          const Divider(),
          Row(
            children: [
              Text('Total allocated', style: Theme.of(context).textTheme.labelMedium),
              const Spacer(),
              Text(
                '${pctSum.toStringAsFixed(1)}%',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: (pctSum - 100).abs() <= 0.05
                          ? context.ledger.positive
                          : context.ledger.negative,
                    ),
              ),
            ],
          ),
        ];

      case SplitMode.shares:
        final map = <String, int>{
          for (final m in members)
            m.id: int.tryParse(_shareCtrls[m.id]?.text.trim() ?? '') ?? 0,
        };
        final preview = SplitCalculator.byShares(totalMinor: totalMinor, sharesByMember: map);
        final byId = {for (final s in preview) s.memberId: s.amountMinor};
        return members.map((m) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                AvatarBadge(member: m, radius: 15),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.name),
                      MoneyText(
                        amountMinor: byId[m.id] ?? 0,
                        currencyCode: _currency.code,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 82,
                  child: TextField(
                    controller: _shareCtrls[m.id],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.right,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      suffixText: '×',
                      hintText: '1',
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList();
    }
  }

  Future<void> _saveExpense() async {
    final group = _group;
    if (group == null) return;

    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _errorMessage = 'Enter a description for this expense.');
      return;
    }

    final totalMinor = _parsedTotalMinor;
    if (totalMinor == null || totalMinor <= 0) {
      setState(() => _errorMessage = 'Enter a valid amount greater than zero.');
      return;
    }

    // Build payers
    final List<ExpenseShare> payers;
    if (!_multiPayer) {
      payers = [ExpenseShare(memberId: _singlePayerId, amountMinor: totalMinor)];
    } else {
      payers = [];
      var paidSum = 0;
      for (final id in group.memberIds) {
        final raw = _payerCtrls[id]?.text.trim() ?? '';
        if (raw.isEmpty) continue;
        final val = _currency.parseToMinor(raw);
        if (val == null) {
          setState(() => _errorMessage = 'One of the payer amounts is invalid.');
          return;
        }
        if (val > 0) {
          payers.add(ExpenseShare(memberId: id, amountMinor: val));
          paidSum += val;
        }
      }
      if (paidSum != totalMinor) {
        setState(() => _errorMessage =
            'Payer amounts must add up to ${_currency.formatMinor(totalMinor)}.');
        return;
      }
    }

    // Build & validate splits
    final List<ExpenseShare> splits;
    switch (_splitMode) {
      case SplitMode.equal:
        if (_equalParticipants.isEmpty) {
          setState(() => _errorMessage = 'Select at least one participant.');
          return;
        }
        splits = SplitCalculator.equal(
          totalMinor: totalMinor,
          memberIds: _equalParticipants.toList(),
        );
      case SplitMode.exact:
        final exactMap = <String, int>{};
        for (final id in group.memberIds) {
          final raw = _exactCtrls[id]?.text.trim() ?? '';
          exactMap[id] = raw.isEmpty ? 0 : (_currency.parseToMinor(raw) ?? -1);
        }
        final err = SplitCalculator.validateExact(
          totalMinor: totalMinor,
          amountsByMember: exactMap,
        );
        if (err != null) {
          setState(() => _errorMessage = err);
          return;
        }
        splits = exactMap.entries
            .map((e) => ExpenseShare(memberId: e.key, amountMinor: e.value))
            .toList();
      case SplitMode.percentage:
        final pctMap = <String, double>{};
        for (final id in group.memberIds) {
          pctMap[id] = double.tryParse(_percentCtrls[id]?.text.trim() ?? '') ?? 0;
        }
        final err = SplitCalculator.validatePercentages(pctMap);
        if (err != null) {
          setState(() => _errorMessage = err);
          return;
        }
        splits = SplitCalculator.byPercentages(
          totalMinor: totalMinor,
          percentsByMember: pctMap,
        );
      case SplitMode.shares:
        final shareMap = <String, int>{};
        for (final id in group.memberIds) {
          shareMap[id] = int.tryParse(_shareCtrls[id]?.text.trim() ?? '') ?? 0;
        }
        final err = SplitCalculator.validateShares(shareMap);
        if (err != null) {
          setState(() => _errorMessage = err);
          return;
        }
        splits = SplitCalculator.byShares(
          totalMinor: totalMinor,
          sharesByMember: shareMap,
        );
    }

    final expense = Expense(
      id: widget.existingExpense?.id ?? IdGenerator.next('e'),
      groupId: group.id,
      title: title,
      amountMinor: totalMinor,
      currencyCode: group.currencyCode,
      category: _category,
      splitMode: _splitMode,
      payers: payers,
      splits: splits,
      date: _date,
      notes: _notesCtrl.text.trim(),
      recurrence: _recurrence,
    );

    await widget.controller.saveExpense(expense);
    if (mounted) Navigator.of(context).pop();
  }
}
