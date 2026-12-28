import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import '../widgets/balance_card.dart';
import '../widgets/transaction_tile.dart';

/// Dashboard screen displaying greeting, total balance, monthly budget card,
/// monthly income/expense summary, and the 5 most recent transactions.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.currentUser,
    required this.transactions,
    required this.onRefresh,
    required this.onSeeAll,
    required this.onAddTap,
    required this.onEditTap,
    required this.onProfileTap,
    required this.onUserUpdated,
  });

  final UserModel currentUser;
  final List<TransactionModel> transactions;
  final Future<void> Function() onRefresh;
  final VoidCallback onSeeAll;
  final VoidCallback onAddTap;
  final ValueChanged<TransactionModel> onEditTap;
  final VoidCallback onProfileTap;
  final ValueChanged<UserModel> onUserUpdated;

  /// Opens the dialog to set or update the logged-in user's monthly budget.
  Future<void> _openBudgetDialog(BuildContext context) async {
    final double? newBudget = await showDialog<double>(
      context: context,
      builder: (BuildContext dialogContext) => _BudgetDialog(
        currentBudget: currentUser.monthlyBudget,
      ),
    );

    if (newBudget == null || !context.mounted) return;

    await DatabaseHelper.instance.updateMonthlyBudget(
      userId: currentUser.id,
      budget: newBudget,
    );
    if (!context.mounted) return;

    onUserUpdated(currentUser.copyWith(monthlyBudget: newBudget));
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text('Monthly budget saved')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final String monthYear = DateFormat('MMMM yyyy').format(now);

    // Compute all-time net balance and current-month income/expense totals.
    double totalBalance = 0;
    double monthlyIncome = 0;
    double monthlyExpense = 0;

    for (final TransactionModel tx in transactions) {
      if (tx.isIncome) {
        totalBalance += tx.amount;
      } else {
        totalBalance -= tx.amount;
      }

      final bool isThisMonth =
          tx.date.year == now.year && tx.date.month == now.month;
      if (isThisMonth) {
        if (tx.isIncome) {
          monthlyIncome += tx.amount;
        } else {
          monthlyExpense += tx.amount;
        }
      }
    }

    // Transactions are already filtered by user_id and sorted newest first.
    final List<TransactionModel> recentTransactions =
        transactions.take(5).toList();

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
              // Greeting header using the logged-in user's name + profile avatar button.
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Assalamualaikum, ${currentUser.name}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: onProfileTap,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.accent, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          currentUser.initials,
                          style: const TextStyle(
                            color: AppTheme.accent,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Solid neon green balance card (all-time net balance).
              BalanceCard(balance: totalBalance),
              const SizedBox(height: 14),

              // Monthly budget progress card directly below the balance card.
              _MonthlyBudgetCard(
                budget: currentUser.monthlyBudget,
                spent: monthlyExpense,
                onTap: () => _openBudgetDialog(context),
              ),
              const SizedBox(height: 14),

              // Side-by-side monthly income and expense summary cards.
              Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      label: 'Income (This Month)',
                      amount: monthlyIncome,
                      accentColor: AppTheme.accent,
                      icon: Icons.arrow_downward_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryCard(
                      label: 'Expense (This Month)',
                      amount: monthlyExpense,
                      accentColor: AppTheme.expenseRed,
                      icon: Icons.arrow_upward_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Recent transactions section header with See All action.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Recent Transactions',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  TextButton(
                    onPressed: onSeeAll,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                    ),
                    child: const Text(
                      'See All',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Empty state or up to 5 latest transaction rows.
              if (recentTransactions.isEmpty)
                _buildEmptyState(context)
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recentTransactions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (BuildContext context, int index) {
                    final TransactionModel tx = recentTransactions[index];
                    return TransactionTile(
                      transaction: tx,
                      onTap: () => onEditTap(tx),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Displays a clean empty state prompt when no records exist yet.
  Widget _buildEmptyState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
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
              Icons.receipt_long_rounded,
              color: AppTheme.textSecondary,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No transactions yet. Tap + to add your first one.',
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

/// Matte dark monthly budget card with green/orange/red threshold progress bar.
class _MonthlyBudgetCard extends StatelessWidget {
  const _MonthlyBudgetCard({
    required this.budget,
    required this.spent,
    required this.onTap,
  });

  final double budget;
  final double spent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool hasBudget = budget > 0;

    if (!hasBudget) {
      return Material(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.border, width: 1),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.track_changes_rounded,
                    color: AppTheme.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Monthly Budget',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Set your monthly budget',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Set',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Color thresholds: <80% neon green, 80-100% orange, >100% red.
    final double ratio = spent / budget;
    final double clampedProgress = ratio.clamp(0.0, 1.0);
    final Color barColor = ratio > 1.0
        ? AppTheme.expenseRed
        : ratio >= 0.8
            ? Colors.orange
            : AppTheme.accent;

    final double difference = budget - spent;
    final String remainingText = difference >= 0
        ? '${AppTheme.formatCurrency(difference)} remaining'
        : '${AppTheme.formatCurrency(difference.abs())} over budget';

    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Monthly Budget',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.edit_outlined,
                    color: AppTheme.textSecondary,
                    size: 16,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${AppTheme.formatCurrency(spent)} of ${AppTheme.formatCurrency(budget)}',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: clampedProgress,
                  minHeight: 8,
                  backgroundColor: AppTheme.background,
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                remainingText,
                style: TextStyle(
                  color: difference >= 0
                      ? AppTheme.textSecondary
                      : AppTheme.expenseRed,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog allowing the user to set or edit their monthly spending budget.
class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.currentBudget});

  final double currentBudget;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final String initial = widget.currentBudget > 0
        ? widget.currentBudget.round().toString()
        : '';
    _controller = TextEditingController(text: initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final double? amount = double.tryParse(_controller.text.trim());
    if (amount == null || amount <= 0) {
      setState(() {
        _errorText = 'Enter a budget amount greater than 0.';
      });
      return;
    }
    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.currentBudget > 0 ? 'Update Monthly Budget' : 'Set Monthly Budget',
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
        ],
        onSubmitted: (_) => _submit(),
        cursorColor: AppTheme.accent,
        style: const TextStyle(color: AppTheme.textPrimary),
        decoration: InputDecoration(
          labelText: 'Budget Amount',
          prefixText: 'Rs ',
          prefixStyle: const TextStyle(
            color: AppTheme.accent,
            fontWeight: FontWeight.w600,
          ),
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.textSecondary,
          ),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _submit,
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.accent,
          ),
          child: const Text(
            'Save',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Matte dark monthly summary card used for Income and Expense totals.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.accentColor,
    required this.icon,
  });

  final String label;
  final double amount;
  final Color accentColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: accentColor,
              size: 16,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppTheme.formatCurrency(amount),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: accentColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}