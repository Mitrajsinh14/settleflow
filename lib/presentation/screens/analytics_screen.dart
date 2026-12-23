import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../domain/ledger_analytics.dart';
import '../../state/ledger_controller.dart';
import '../widgets/common_widgets.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({
    super.key,
    required this.controller,
  });

  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    final currencyCode = controller.defaultCurrencyCode;
    final monthly = LedgerAnalytics.lastMonths(
      expenses: controller.expenses,
      referenceDate: DateTime.now(),
      monthCount: 6,
      currencyCode: currencyCode,
    );
    final categories = LedgerAnalytics.byCategory(
      expenses: controller.expenses,
      currencyCode: currencyCode,
    );
    final totalAllTime = controller.expenses
        .where((e) => e.currencyCode == currencyCode)
        .fold<int>(0, (sum, e) => sum + e.amountMinor);
    final thisMonthSpend = monthly.isNotEmpty ? monthly.last.amountMinor : 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Text('Insights', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 2),
        Text(
          'Shared spending analytics ($currencyCode)',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),

        // KPI Row
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('This month', style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 4),
                      MoneyText(
                        amountMinor: thisMonthSpend,
                        currencyCode: currencyCode,
                        trimZeroDecimals: true,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total tracked', style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 4),
                      MoneyText(
                        amountMinor: totalAllTime,
                        currencyCode: currencyCode,
                        trimZeroDecimals: true,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Monthly Bar Chart Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('6-month trend', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Combined expense volume across your groups',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                MonthlySpendBarChart(
                  months: monthly,
                  currencyCode: currencyCode,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Category Breakdown
        Text('Spending by category', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        if (categories.isEmpty)
          const EmptyStateCard(
            icon: Icons.pie_chart_outline_rounded,
            title: 'No spending data yet',
            subtitle: 'Add expenses to see your category breakdown.',
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: categories.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CategoryIconBadge(category: item.category, size: 34),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.category.label,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              '${(item.percentage * 100).toStringAsFixed(0)}%',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(width: 10),
                            MoneyText(
                              amountMinor: item.amountMinor,
                              currencyCode: currencyCode,
                              trimZeroDecimals: true,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: item.percentage,
                            minHeight: 6,
                            color: item.category.color,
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
    );
  }
}
