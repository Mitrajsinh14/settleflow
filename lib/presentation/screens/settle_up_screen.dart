import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/currency.dart';
import '../../domain/models.dart';
import '../../state/ledger_controller.dart';
import '../widgets/common_widgets.dart';

class SettleUpScreen extends StatefulWidget {
  const SettleUpScreen({
    super.key,
    required this.controller,
    this.initialGroupId,
    this.initialFromMemberId,
    this.initialToMemberId,
    this.initialAmountMinor,
  });

  final LedgerController controller;
  final String? initialGroupId;
  final String? initialFromMemberId;
  final String? initialToMemberId;
  final int? initialAmountMinor;

  @override
  State<SettleUpScreen> createState() => _SettleUpScreenState();
}

class _SettleUpScreenState extends State<SettleUpScreen> {
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  late String _groupId;
  late String _fromMemberId;
  late String _toMemberId;
  PaymentMethod _method = PaymentMethod.upi;
  DateTime _date = DateTime.now();
  String? _error;

  ExpenseGroup? get _group => widget.controller.groupById(_groupId);
  CurrencyConfig get _currency =>
      Currencies.byCode(_group?.currencyCode ?? widget.controller.defaultCurrencyCode);

  @override
  void initState() {
    super.initState();
    _groupId = widget.initialGroupId ?? widget.controller.groups.first.id;
    final members = _group?.memberIds ?? [];
    _fromMemberId = widget.initialFromMemberId ??
        (members.isNotEmpty ? members.first : widget.controller.currentUser.id);
    _toMemberId = widget.initialToMemberId ??
        members.firstWhere((id) => id != _fromMemberId, orElse: () => _fromMemberId);
    if (widget.initialAmountMinor != null && widget.initialAmountMinor! > 0) {
      _amountCtrl.text = _currency.formatPlain(widget.initialAmountMinor!);
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final group = _group;
    final members = group != null ? widget.controller.membersInGroup(group) : <Member>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Record Settlement')),
      body: group == null
          ? const Center(child: Text('Create a group first.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.ledger.negativeSoft,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(color: context.ledger.negative, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _groupId,
                          decoration: const InputDecoration(labelText: 'Group'),
                          items: widget.controller.groups
                              .map((g) => DropdownMenuItem(value: g.id, child: Text(g.name)))
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() {
                              _groupId = v;
                              final g = widget.controller.groupById(v)!;
                              _fromMemberId = g.memberIds.first;
                              _toMemberId = g.memberIds.length > 1
                                  ? g.memberIds[1]
                                  : g.memberIds.first;
                            });
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _fromMemberId,
                                decoration: const InputDecoration(labelText: 'Payer'),
                                items: members
                                    .map((m) => DropdownMenuItem(
                                          value: m.id,
                                          child: Text(m.shortName),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _fromMemberId = v);
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: IconButton(
                                tooltip: 'Swap payer & payee',
                                onPressed: () => setState(() {
                                  final tmp = _fromMemberId;
                                  _fromMemberId = _toMemberId;
                                  _toMemberId = tmp;
                                }),
                                icon: const Icon(Icons.swap_horiz_rounded),
                              ),
                            ),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _toMemberId,
                                decoration: const InputDecoration(labelText: 'Recipient'),
                                items: members
                                    .map((m) => DropdownMenuItem(
                                          value: m.id,
                                          child: Text(m.shortName),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _toMemberId = v);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _amountCtrl,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                          decoration: InputDecoration(
                            labelText: 'Amount (${_currency.code})',
                            prefixText: '${_currency.symbol} ',
                            hintText: '0.00',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Payment method',
                            style: Theme.of(context).textTheme.labelMedium),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: PaymentMethod.values.map((m) {
                            return ChoiceChip(
                              label: Text(m.label),
                              selected: _method == m,
                              onSelected: (_) => setState(() => _method = m),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _date,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now().add(const Duration(days: 30)),
                            );
                            if (picked != null) setState(() => _date = picked);
                          },
                          icon: const Icon(Icons.calendar_today_rounded, size: 16),
                          label: Text('Date: ${formatShortDate(_date)}'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _notesCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Reference / Note (optional)',
                            hintText: 'UPI ref ID or memo',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _submit,
                    child: const Text('Save Settlement'),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _submit() async {
    final group = _group;
    if (group == null) return;
    if (_fromMemberId == _toMemberId) {
      setState(() => _error = 'Payer and recipient must be different people.');
      return;
    }
    final amountMinor = _currency.parseToMinor(_amountCtrl.text);
    if (amountMinor == null || amountMinor <= 0) {
      setState(() => _error = 'Enter a valid settlement amount.');
      return;
    }
    await widget.controller.addSettlement(
      groupId: group.id,
      fromMemberId: _fromMemberId,
      toMemberId: _toMemberId,
      amountMinor: amountMinor,
      currencyCode: group.currencyCode,
      method: _method,
      date: _date,
      notes: _notesCtrl.text.trim(),
    );
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settlement recorded')),
      );
    }
  }
}
