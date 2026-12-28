import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../data/categories.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';

/// Displays current-month expense analytics for the logged-in user using a
/// donut chart, category breakdown list, and system share summary.
class StatsScreen extends StatelessWidget {
  const StatsScreen({
    super.key,
    required this.currentUser,
    required this.transactions,
    required this.onRefresh,
  });

  final UserModel currentUser;
  final List<TransactionModel> transactions;
  final Future<void> Function() onRefresh;

  /// Builds and shares a plain-text monthly summary via the system share sheet.
  Future<void> _shareSummary({
    required String monthYear,
    required double totalIncome,
    required double totalExpense,
    required List<_CategorySpending> breakdown,
  }) async {
    final double balance = totalIncome - totalExpense;
    final StringBuffer buffer = StringBuffer()
      ..writeln('Pocket Kharcha — $monthYear')
      ..writeln('Account: ${currentUser.name}')
      ..writeln()
      ..writeln('Total Income: ${AppTheme.formatCurrency(totalIncome)}')
      ..writeln('Total Expense: ${AppTheme.formatCurrency(totalExpense)}')
      ..writeln('Balance: ${AppTheme.formatCurrency(balance)}')
      ..writeln()
      ..writeln('Expense Breakdown:');

    if (breakdown.isEmpty || totalExpense <= 0) {
      buffer.writeln('• No expenses recorded this month.');
    } else {
      for (final _CategorySpending item in breakdown) {
        final int percent = ((item.amount / totalExpense) * 100).round();
        buffer.writeln(
          '• ${item.category.name}: ${AppTheme.formatCurrency(item.amount)} ($percent%)',
        );
      }
    }

    await SharePlus.instance.share(
      ShareParams(
        text: buffer.toString().trim(),
        subject: 'Pocket Kharcha — $monthYear Summary',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final String monthYear = DateFormat('MMMM yyyy').format(now);

    // Gather current-month income, expense, and category totals.
    final Map<String, double> totalsByCategory = <String, double>{};
    double totalIncome = 0;
    double totalExpense = 0;

    for (final TransactionModel tx in transactions) {
      final bool isCurrentMonth =
          tx.date.year == now.year && tx.date.month == now.month;

      if (!isCurrentMonth) continue;

      if (tx.isIncome) {
        totalIncome += tx.amount;
      } else {
        totalsByCategory[tx.category] =
            (totalsByCategory[tx.category] ?? 0) + tx.amount;
        totalExpense += tx.amount;
      }
    }

    // Build sorted breakdown entries (highest spending category first).
    final List<_CategorySpending> breakdown = totalsByCategory.entries
        .where((MapEntry<String, double> e) => e.value > 0)
        .map(
          (MapEntry<String, double> e) => _CategorySpending(
            category: AppCategories.getByName(e.key),
            amount: e.value,
          ),
        )
        .toList()
      ..sort(
        (_CategorySpending a, _CategorySpending b) =>
            b.amount.compareTo(a.amount),
      );

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppTheme.accent,
        backgroundColor: AppTheme.surface,
        onRefresh: onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Heading row with Share monthly summary button.
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stats',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          monthYear,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontSize: 13,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _shareSummary(
                      monthYear: monthYear,
                      totalIncome: totalIncome,
                      totalExpense: totalExpense,
                      breakdown: breakdown,
                    ),
                    icon: const Icon(Icons.share_rounded, size: 16),
                    label: const Text(
                      'Share',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accent,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Guard against rendering an empty/broken chart when there is no spending.
              if (breakdown.isEmpty || totalExpense <= 0)
                _buildEmptyState(context)
              else ...[
                _buildDonutChartCard(context, breakdown, totalExpense),
                const SizedBox(height: 24),
                Text(
                  'Spending by Category',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: breakdown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (BuildContext context, int index) {
                    final _CategorySpending item = breakdown[index];
                    final double ratio =
                        (item.amount / totalExpense).clamp(0.0, 1.0);
                    return _CategoryBreakdownTile(
                      item: item,
                      ratio: ratio,
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Renders the fl_chart donut chart with total monthly expense centered inside.
  Widget _buildDonutChartCard(
    BuildContext context,
    List<_CategorySpending> breakdown,
    double totalExpense,
  ) {
    final List<PieChartSectionData> sections = breakdown
        .map(
          (_CategorySpending item) => PieChartSectionData(
            value: item.amount,
            color: item.category.color,
            showTitle: false,
            radius: 28,
          ),
        )
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border, width: 1),
      ),
      child: SizedBox(
        height: 230,
        child: Stack(
          alignment: Alignment.center,
          children: [
            PieChart(
              PieChartData(
                sections: sections,
                centerSpaceRadius: 72,
                sectionsSpace: 3,
                startDegreeOffset: -90,
                borderData: FlBorderData(show: false),
              ),
            ),
            // Centered label and total expense inside the donut hole.
            SizedBox(
              width: 128,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Total Expense',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                        ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      AppTheme.formatCurrency(totalExpense),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppTheme.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Displays a clean empty state when the current month has no expenses.
  Widget _buildEmptyState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border, width: 1),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppTheme.background,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.pie_chart_outline_rounded,
              color: AppTheme.textSecondary,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No expenses this month yet.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                ),
          ),
        ],
      ),
    );
  }
}

/// Holds a category definition paired with its monthly expense sum.
class _CategorySpending {
  const _CategorySpending({
    required this.category,
    required this.amount,
  });

  final CategoryItem category;
  final double amount;
}

/// Row card showing category icon, name, spent amount, percentage,
/// and a thin progress bar colored with the category's own color.
class _CategoryBreakdownTile extends StatelessWidget {
  const _CategoryBreakdownTile({
    required this.item,
    required this.ratio,
  });

  final _CategorySpending item;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final int percent = (ratio * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: item.category.color.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(
              item.category.icon,
              color: item.category.color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AppTheme.formatCurrency(item.amount),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$percent%',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor: AppTheme.background,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(item.category.color),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}