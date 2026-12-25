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
    _selectSmartDefaults(
      explicitFrom: widget.initialFromMemberId,
      explicitTo: widget.initialToMemberId,
      explicitAmount: widget.initialAmountMinor,
    );
    _amountCtrl.addListener(_onAmountEdited);
  }

  void _onAmountEdited() {
    if (mounted) {
      setState(() => _error = null);
    }
  }

  /// Automatically chooses the real debt direction (debtor pays creditor)
  /// instead of blindly defaulting to currentUser -> member[1], which could
  /// accidentally double a balance when the other person owes you.
  void _selectSmartDefaults({
    String? explicitFrom,
    String? explicitTo,
    int? explicitAmount,
  }) {
    final group = _group;
    if (group == null || group.memberIds.isEmpty) {
      _fromMemberId = widget.controller.currentUser.id;
      _toMemberId = widget.controller.currentUser.id;
      return;
    }

    if (explicitFrom != null && explicitTo != null) {
      _fromMemberId = explicitFrom;
      _toMemberId = explicitTo;
      if (explicitAmount != null && explicitAmount > 0) {
        _amountCtrl.text = _currency.formatPlain(explicitAmount);
      } else {
        final owed = widget.controller.debtBetweenInGroup(group, _fromMemberId, _toMemberId);
        if (owed > 0) {
          _amountCtrl.text = _currency.formatPlain(owed);
        }
      }
      return;
    }

    final transfers = widget.controller.transfersForGroup(group);
    final myId = widget.controller.currentUser.id;
    final myTransfer = transfers.cast<DebtTransfer?>().firstWhere(
          (t) => t != null && (t.fromMemberId == myId || t.toMemberId == myId),
          orElse: () => transfers.isNotEmpty ? transfers.first : null,
        );

    if (myTransfer != null) {
      _fromMemberId = myTransfer.fromMemberId;
      _toMemberId = myTransfer.toMemberId;
      _amountCtrl.text = _currency.formatPlain(myTransfer.amountMinor);
    } else {
      _fromMemberId = group.memberIds.first;
      _toMemberId =
          group.memberIds.length > 1 ? group.memberIds[1] : group.memberIds.first;
      _amountCtrl.clear();
    }
  }

  void _applyTransfer(DebtTransfer transfer) {
    setState(() {
      _fromMemberId = transfer.fromMemberId;
      _toMemberId = transfer.toMemberId;
      _amountCtrl.text = _currency.formatPlain(transfer.amountMinor);
      _error = null;
    });
  }

  void _swapMembers() {
    setState(() {
      final tmp = _fromMemberId;
      _fromMemberId = _toMemberId;
      _toMemberId = tmp;
      _error = null;
    });
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onAmountEdited);
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final group = _group;
    final members = group != null ? widget.controller.membersInGroup(group) : <Member>[];
    final transfers = group != null ? widget.controller.transfersForGroup(group) : <DebtTransfer>[];
    final ledger = context.ledger;

    // Positive means _fromMemberId owes _toMemberId.
    // Negative means _toMemberId actually owes _fromMemberId (reverse direction!).
    final signedDebt = group != null
        ? widget.controller.debtBetweenInGroup(group, _fromMemberId, _toMemberId)
        : 0;
    final enteredMinor = _currency.parseToMinor(_amountCtrl.text) ?? 0;
    final fromName = widget.controller.memberName(_fromMemberId, short: true);
    final toName = widget.controller.memberName(_toMemberId, short: true);

    final isReverseDirection = signedDebt < 0;
    final isAlreadySettled = signedDebt == 0 && _fromMemberId != _toMemberId;
    final isOverpayment = signedDebt > 0 && enteredMinor > signedDebt;
    final remainingAfter = signedDebt - enteredMinor;

    return Scaffold(
      appBar: AppBar(title: const Text('Smart Settle Up')),
      body: group == null
          ? const Center(child: Text('Create a group first.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: [
                if (_error != null) ...[
                  _BannerCard(
                    color: ledger.negative,
                    background: ledger.negativeSoft,
                    icon: Icons.error_outline_rounded,
                    message: _error!,
                  ),
                  const SizedBox(height: 12),
                ],

                // Pending repayments quick-select strip
                if (transfers.isNotEmpty) ...[
                  Text(
                    'Pending balances in ${group.name}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 64,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: transfers.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (ctx, i) {
                        final t = transfers[i];
                        final selected = t.fromMemberId == _fromMemberId &&
                            t.toMemberId == _toMemberId;
                        final f = widget.controller.memberName(t.fromMemberId, short: true);
                        final to = widget.controller.memberName(t.toMemberId, short: true);
                        return InkWell(
                          onTap: () => _applyTransfer(t),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? context.colors.primaryContainer
                                  : Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(AppRadii.md),
                              border: Border.all(
                                color: selected
                                    ? context.colors.primary
                                    : ledger.border,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$f → $to',
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                        color: context.colors.onSurface,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                MoneyText(
                                  amountMinor: t.amountMinor,
                                  currencyCode: t.currencyCode,
                                  trimZeroDecimals: true,
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                        color: selected
                                            ? context.colors.primary
                                            : ledger.negative,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Main settlement card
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
                              _error = null;
                              _selectSmartDefaults();
                            });
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('from_$_groupId$_fromMemberId'),
                                initialValue: _fromMemberId,
                                decoration: const InputDecoration(labelText: 'Paid by'),
                                items: members
                                    .map((m) => DropdownMenuItem(
                                          value: m.id,
                                          child: Text(m.shortName),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v == null) return;
                                  setState(() {
                                    _fromMemberId = v;
                                    _error = null;
                                  });
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: IconButton(
                                tooltip: 'Swap payer & recipient',
                                onPressed: _swapMembers,
                                icon: const Icon(Icons.swap_horiz_rounded),
                              ),
                            ),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('to_$_groupId$_toMemberId'),
                                initialValue: _toMemberId,
                                decoration: const InputDecoration(labelText: 'Paid to'),
                                items: members
                                    .map((m) => DropdownMenuItem(
                                          value: m.id,
                                          child: Text(m.shortName),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v == null) return;
                                  setState(() {
                                    _toMemberId = v;
                                    _error = null;
                                  });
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
                        if (signedDebt > 0) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ActionChip(
                                label: Text(
                                  'Full ${_currency.formatMinor(signedDebt, trimZeroDecimals: true)}',
                                ),
                                onPressed: () => _amountCtrl.text =
                                    _currency.formatPlain(signedDebt),
                              ),
                              if (signedDebt >= 2)
                                ActionChip(
                                  label: Text(
                                    '50% ${_currency.formatMinor(signedDebt ~/ 2, trimZeroDecimals: true)}',
                                  ),
                                  onPressed: () => _amountCtrl.text =
                                      _currency.formatPlain(signedDebt ~/ 2),
                                ),
                              if (signedDebt >= 4)
                                ActionChip(
                                  label: Text(
                                    '25% ${_currency.formatMinor(signedDebt ~/ 4, trimZeroDecimals: true)}',
                                  ),
                                  onPressed: () => _amountCtrl.text =
                                      _currency.formatPlain(signedDebt ~/ 4),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Smart Direction & Live Balance Impact Card
                if (isReverseDirection)
                  _BannerCard(
                    color: ledger.warning,
                    background: ledger.warningSoft,
                    icon: Icons.warning_amber_rounded,
                    message:
                        '$toName actually owes $fromName ${_currency.formatMinor(signedDebt.abs(), trimZeroDecimals: true)}. '
                        'Recording $fromName → $toName will increase the balance instead of settling it.',
                    actionLabel: 'Fix Direction',
                    onAction: () {
                      _swapMembers();
                      _amountCtrl.text = _currency.formatPlain(signedDebt.abs());
                    },
                  )
                else if (isAlreadySettled)
                  _BannerCard(
                    color: ledger.inkSecondary,
                    background: ledger.surfaceAlt,
                    icon: Icons.check_circle_outline_rounded,
                    message:
                        '$fromName and $toName are already settled up in ${group.name}. '
                        'Recording a payment now will create a new credit balance.',
                  )
                else if (signedDebt > 0)
                  Card(
                    color: isOverpayment ? ledger.warningSoft : ledger.positiveSoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      side: BorderSide(
                        color: (isOverpayment ? ledger.warning : ledger.positive)
                            .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isOverpayment
                                    ? Icons.warning_amber_rounded
                                    : remainingAfter == 0
                                        ? Icons.check_circle_rounded
                                        : Icons.trending_down_rounded,
                                size: 18,
                                color: isOverpayment ? ledger.warning : ledger.positive,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isOverpayment
                                      ? 'Overpayment: ${_currency.formatMinor(enteredMinor - signedDebt, trimZeroDecimals: true)} more than owed'
                                      : remainingAfter == 0
                                          ? 'Clears full balance to ${_currency.formatMinor(0)}'
                                          : 'Remaining after payment: ${_currency.formatMinor(remainingAfter, trimZeroDecimals: true)}',
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                        color: isOverpayment
                                            ? ledger.warning
                                            : ledger.positive,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (enteredMinor / signedDebt).clamp(0.0, 1.0),
                              minHeight: 6,
                              color: isOverpayment ? ledger.warning : ledger.positive,
                              backgroundColor: Colors.white.withValues(alpha: 0.55),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Current: $fromName owes $toName ${_currency.formatMinor(signedDebt, trimZeroDecimals: true)}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: isOverpayment ? ledger.warning : ledger.positive,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 14),

                // Payment Method, Date & Notes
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
                  child: FilledButton.icon(
                    onPressed: () => _submit(
                      signedDebt: signedDebt,
                      isReverseDirection: isReverseDirection,
                      isAlreadySettled: isAlreadySettled,
                      isOverpayment: isOverpayment,
                    ),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: Text(
                      signedDebt > 0 && enteredMinor == signedDebt
                          ? 'Mark Fully Settled'
                          : 'Save Settlement',
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _submit({
    required int signedDebt,
    required bool isReverseDirection,
    required bool isAlreadySettled,
    required bool isOverpayment,
  }) async {
    final group = _group;
    if (group == null) return;
    if (_fromMemberId == _toMemberId) {
      setState(() => _error = 'Payer and recipient must be different people.');
      return;
    }
    final amountMinor = _currency.parseToMinor(_amountCtrl.text);
    if (amountMinor == null || amountMinor <= 0) {
      setState(() => _error = 'Enter a valid settlement amount greater than zero.');
      return;
    }

    if (isReverseDirection || isOverpayment || isAlreadySettled) {
      final fromName = widget.controller.memberName(_fromMemberId, short: true);
      final toName = widget.controller.memberName(_toMemberId, short: true);
      final title = isReverseDirection
          ? 'Reverse payment direction?'
          : isOverpayment
              ? 'Overpay this balance?'
              : 'Already settled up';
      final body = isReverseDirection
          ? '$toName currently owes $fromName ${_currency.formatMinor(signedDebt.abs(), trimZeroDecimals: true)}. '
              'Recording $fromName paying $toName will increase the debt instead of reducing it.'
          : isOverpayment
              ? 'You entered ${_currency.formatMinor(amountMinor, trimZeroDecimals: true)}, which is '
                  '${_currency.formatMinor(amountMinor - signedDebt, trimZeroDecimals: true)} more than owed. '
                  'Continue anyway?'
              : '$fromName and $toName have a zero balance in ${group.name}. '
                  'Recording ${_currency.formatMinor(amountMinor, trimZeroDecimals: true)} will create a new balance.';

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            if (isReverseDirection)
              OutlinedButton(
                onPressed: () {
                  Navigator.of(ctx).pop(false);
                  _swapMembers();
                  _amountCtrl.text = _currency.formatPlain(signedDebt.abs());
                },
                child: const Text('Fix Direction'),
              ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Record Anyway'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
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
      final remaining = signedDebt - amountMinor;
      final msg = signedDebt > 0 && remaining == 0
          ? 'Settled up! Balance is now ${_currency.formatMinor(0)}.'
          : 'Settlement recorded';
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.color,
    required this.background,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final Color color;
  final Color background;
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: color,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  foregroundColor: color,
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: Text(
                  actionLabel!,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
