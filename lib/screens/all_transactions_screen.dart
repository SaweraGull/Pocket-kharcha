import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/transaction_model.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_tile.dart';

/// Displays all transactions belonging to the logged-in user with live search,
/// type filter chips, category filter chips, date headers, tap-to-edit,
/// and swipe-to-delete.
class AllTransactionsScreen extends StatefulWidget {
  const AllTransactionsScreen({
    super.key,
    required this.currentUser,
    required this.transactions,
    required this.onRefresh,
    required this.onEditTap,
    required this.onDelete,
  });

  final UserModel currentUser;
  final List<TransactionModel> transactions;
  final Future<void> Function() onRefresh;
  final ValueChanged<TransactionModel> onEditTap;
  final Future<void> Function(int id) onDelete;

  @override
  State<AllTransactionsScreen> createState() => _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends State<AllTransactionsScreen> {
  static const List<String> _typeFilters = <String>['All', 'Income', 'Expense'];
  static const List<String> _categoryFilters = <String>[
    'All',
    'Food',
    'Transport',
    'Education',
    'Mobile',
    'Shopping',
    'Other',
    'Income',
  ];
  static final DateFormat _headerDateFormat = DateFormat('d MMM yyyy');

  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _selectedTypeFilter = 'All';
  String _selectedCategoryFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Combines search text (title), type filter, and category filter together.
  List<TransactionModel> _applyFilters() {
    final String query = _searchQuery.trim().toLowerCase();

    return widget.transactions.where((TransactionModel tx) {
      if (_selectedTypeFilter == 'Income' && !tx.isIncome) {
        return false;
      }
      if (_selectedTypeFilter == 'Expense' && tx.isIncome) {
        return false;
      }
      if (_selectedCategoryFilter != 'All' &&
          tx.category != _selectedCategoryFilter) {
        return false;
      }
      if (query.isNotEmpty && !tx.title.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();
  }

  /// Returns "Today", "Yesterday", or a formatted date like "12 Dec 2026".
  String _formatDateHeader(DateTime date) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime yesterday = today.subtract(const Duration(days: 1));
    final DateTime target = DateTime(date.year, date.month, date.day);

    if (target == today) {
      return 'Today';
    }
    if (target == yesterday) {
      return 'Yesterday';
    }
    return _headerDateFormat.format(target);
  }

  /// Flattens grouped transactions into ordered header and row entries.
  List<_ListEntry> _buildGroupedEntries(List<TransactionModel> filtered) {
    final Map<DateTime, List<TransactionModel>> grouped =
        <DateTime, List<TransactionModel>>{};

    for (final TransactionModel tx in filtered) {
      final DateTime dayKey = DateTime(tx.date.year, tx.date.month, tx.date.day);
      grouped.putIfAbsent(dayKey, () => <TransactionModel>[]).add(tx);
    }

    // Sort date groups newest first.
    final List<DateTime> sortedDays = grouped.keys.toList()
      ..sort((DateTime a, DateTime b) => b.compareTo(a));

    final List<_ListEntry> entries = <_ListEntry>[];
    for (final DateTime day in sortedDays) {
      entries.add(_ListEntry.header(_formatDateHeader(day)));
      for (final TransactionModel tx in grouped[day]!) {
        entries.add(_ListEntry.transaction(tx));
      }
    }
    return entries;
  }

  /// Shows a confirmation dialog before deleting a swiped transaction.
  Future<bool> _confirmDelete() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Delete this transaction?'),
          content: const Text(
            'This will permanently remove the entry from your records.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.textSecondary,
              ),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.expenseRed,
              ),
              child: const Text(
                'Delete',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
    return confirmed == true;
  }

  /// Deletes the record scoped to currentUser.id and shows a confirmation SnackBar.
  Future<void> _handleDelete(TransactionModel tx) async {
    final int? id = tx.id;
    if (id == null) return;

    await widget.onDelete(id);
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text('Transaction deleted')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final List<TransactionModel> filtered = _applyFilters();
    final List<_ListEntry> entries = _buildGroupedEntries(filtered);

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: Text(
              'All Transactions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          const SizedBox(height: 12),

          // Live case-insensitive search bar by transaction title.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: TextField(
              controller: _searchController,
              onChanged: (String value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              cursorColor: AppTheme.accent,
              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search by title...',
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppTheme.textSecondary,
                  size: 20,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppTheme.textSecondary,
                          size: 18,
                        ),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Type filter chips: All / Income / Expense.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: _typeFilters.map((String filter) {
                final bool isSelected = _selectedTypeFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    showCheckmark: false,
                    onSelected: (_) {
                      setState(() {
                        _selectedTypeFilter = filter;
                      });
                    },
                    selectedColor: AppTheme.accent,
                    backgroundColor: AppTheme.surface,
                    side: BorderSide(
                      color: isSelected ? AppTheme.accent : AppTheme.border,
                      width: 1,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.black : AppTheme.textSecondary,
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),

          // Category filter chips: All + 6 expense categories + Income.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: _categoryFilters.map((String category) {
                final bool isSelected = _selectedCategoryFilter == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: isSelected,
                    showCheckmark: false,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategoryFilter = category;
                      });
                    },
                    selectedColor: AppTheme.accent.withValues(alpha: 0.18),
                    backgroundColor: AppTheme.surface,
                    side: BorderSide(
                      color: isSelected ? AppTheme.accent : AppTheme.border,
                      width: 1,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppTheme.accent
                          : AppTheme.textSecondary,
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // Scrollable grouped transaction list or empty state.
          Expanded(
            child: RefreshIndicator(
              color: AppTheme.accent,
              backgroundColor: AppTheme.surface,
              onRefresh: widget.onRefresh,
              child: filtered.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 24, 18, 36),
                      children: [_buildEmptyState(context)],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 36),
                      itemCount: entries.length,
                      itemBuilder: (BuildContext context, int index) {
                        final _ListEntry entry = entries[index];

                        if (entry.isHeader) {
                          return Padding(
                            padding: EdgeInsets.only(
                              top: index == 0 ? 4 : 18,
                              bottom: 10,
                            ),
                            child: Text(
                              entry.headerLabel!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          );
                        }

                        final TransactionModel tx = entry.transaction!;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Dismissible(
                            key: ValueKey<String>(
                              'tx_${tx.id ?? tx.hashCode}_${tx.date.toIso8601String()}',
                            ),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: AppTheme.expenseRed,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.delete_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            confirmDismiss: (_) async {
                              if (tx.id == null) return false;
                              return _confirmDelete();
                            },
                            onDismissed: (_) => _handleDelete(tx),
                            child: TransactionTile(
                              transaction: tx,
                              onTap: () => widget.onEditTap(tx),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// Displays a clean empty state when search or filters return no results.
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
              Icons.search_off_rounded,
              color: AppTheme.textSecondary,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No transactions found',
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

/// Internal union-like entry holding either a date header or a transaction row.
class _ListEntry {
  const _ListEntry.header(this.headerLabel) : transaction = null;
  const _ListEntry.transaction(this.transaction) : headerLabel = null;

  final String? headerLabel;
  final TransactionModel? transaction;

  bool get isHeader => headerLabel != null;
}