import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/currency.dart';
import '../../domain/ledger_analytics.dart';
import '../../domain/models.dart';

String formatShortDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);
  final diff = today.difference(target).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (date.year == now.year) return '${date.day} ${months[date.month - 1]}';
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

/// Renders an exact integer-minor-unit amount using tabular numerals so
/// financial columns align cleanly like a native banking ledger.
class MoneyText extends StatelessWidget {
  const MoneyText({
    super.key,
    required this.amountMinor,
    required this.currencyCode,
    this.style,
    this.showSign = false,
    this.trimZeroDecimals = false,
    this.colorBySign = false,
  });

  final int amountMinor;
  final String currencyCode;
  final TextStyle? style;
  final bool showSign;
  final bool trimZeroDecimals;
  final bool colorBySign;

  @override
  Widget build(BuildContext context) {
    final currency = Currencies.byCode(currencyCode);
    final ledger = context.ledger;
    Color? color = style?.color;
    if (colorBySign) {
      if (amountMinor > 0) {
        color = ledger.positive;
      } else if (amountMinor < 0) {
        color = ledger.negative;
      } else {
        color = ledger.inkMuted;
      }
    }

    final merged = (style ?? Theme.of(context).textTheme.bodyLarge!).copyWith(
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Text(
      currency.formatMinor(
        amountMinor,
        showSign: showSign,
        trimZeroDecimals: trimZeroDecimals,
      ),
      style: merged,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class AvatarBadge extends StatelessWidget {
  const AvatarBadge({
    super.key,
    required this.member,
    this.radius = 18,
  });

  final Member member;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bg = AppColors.avatarPalette[member.colorIndex % AppColors.avatarPalette.length];
    return CircleAvatar(
      radius: radius,
      backgroundColor: bg.withValues(alpha: 0.16),
      child: Text(
        member.initials,
        style: TextStyle(
          color: bg,
          fontSize: radius * 0.68,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
    );
  }
}

class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.category,
    this.size = 40,
  });

  final ExpenseCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Icon(
        category.icon,
        color: category.color,
        size: size * 0.52,
      ),
    );
  }
}

class BalancePill extends StatelessWidget {
  const BalancePill({
    super.key,
    required this.netMinor,
    required this.currencyCode,
    this.compact = false,
  });

  final int netMinor;
  final String currencyCode;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ledger = context.ledger;
    final currency = Currencies.byCode(currencyCode);

    final (Color fg, Color bg, String label) = switch (netMinor.sign) {
      1 => (
          ledger.positive,
          ledger.positiveSoft,
          compact
              ? '+${currency.formatMinor(netMinor, trimZeroDecimals: true)}'
              : 'Gets ${currency.formatMinor(netMinor, trimZeroDecimals: true)}',
        ),
      -1 => (
          ledger.negative,
          ledger.negativeSoft,
          compact
              ? '-${currency.formatMinor(netMinor.abs(), trimZeroDecimals: true)}'
              : 'Owes ${currency.formatMinor(netMinor.abs(), trimZeroDecimals: true)}',
        ),
      _ => (ledger.inkMuted, ledger.surfaceAlt, 'Settled'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel!,
              style: TextStyle(
                color: context.colors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: context.ledger.surfaceAlt,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: context.ledger.inkMuted, size: 24),
            ),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class MonthlySpendBarChart extends StatelessWidget {
  const MonthlySpendBarChart({
    super.key,
    required this.months,
    required this.currencyCode,
  });

  final List<MonthlySpend> months;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final maxAmount = months.fold<int>(0, (m, e) => e.amountMinor > m ? e.amountMinor : m);
    final safeMax = maxAmount == 0 ? 1 : maxAmount;
    final primary = context.colors.primary;
    final trackColor = context.ledger.surfaceAlt;
    final labelStyle = Theme.of(context).textTheme.bodySmall!;
    final currency = Currencies.byCode(currencyCode);

    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: months.asMap().entries.map((entry) {
          final isLatest = entry.key == months.length - 1;
          final m = entry.value;
          final fraction = (m.amountMinor / safeMax).clamp(0.0, 1.0);
          final compactValue = m.amountMinor == 0
              ? '—'
              : _compactMoney(currency, m.amountMinor);

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    compactValue,
                    style: labelStyle.copyWith(
                      fontSize: 10,
                      fontWeight: isLatest ? FontWeight.w700 : FontWeight.w500,
                      color: isLatest ? context.colors.onSurface : context.ledger.inkMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: m.amountMinor == 0 ? 0.04 : fraction.clamp(0.08, 1.0),
                        widthFactor: 0.72,
                        child: Container(
                          decoration: BoxDecoration(
                            color: isLatest
                                ? primary
                                : (m.amountMinor == 0
                                    ? trackColor
                                    : primary.withValues(alpha: 0.28)),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                              bottom: Radius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    m.shortLabel,
                    style: labelStyle.copyWith(
                      fontWeight: isLatest ? FontWeight.w700 : FontWeight.w500,
                      color: isLatest ? context.colors.onSurface : context.ledger.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  static String _compactMoney(CurrencyConfig currency, int amountMinor) {
    final major = amountMinor / currency.minorFactor;
    if (major >= 100000) {
      return '${currency.symbol}${(major / 100000).toStringAsFixed(1)}L';
    }
    if (major >= 1000) {
      return '${currency.symbol}${(major / 1000).toStringAsFixed(1)}k';
    }
    return '${currency.symbol}${major.toStringAsFixed(0)}';
  }
}
