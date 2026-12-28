import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/categories.dart';
import '../db/database_helper.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';

/// Form screen for adding a new transaction or editing an existing one.
/// Scopes every saved record to the logged-in user's ID and pops with `true`.
class AddEditScreen extends StatefulWidget {
  const AddEditScreen({
    super.key,
    required this.currentUser,
    this.transaction,
  });

  final UserModel currentUser;

  /// Null in Add mode; non-null in Edit mode (pre-fills the form).
  final TransactionModel? transaction;

  @override
  State<AddEditScreen> createState() => _AddEditScreenState();
}

class _AddEditScreenState extends State<AddEditScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();

  late String _selectedType;
  String? _selectedCategory;
  late DateTime _selectedDate;
  bool _isSaving = false;

  static final DateFormat _dateFormat = DateFormat('d MMM yyyy');

  bool get _isEditing => widget.transaction != null;
  bool get _isExpense => _selectedType == 'expense';

  @override
  void initState() {
    super.initState();
    final TransactionModel? existing = widget.transaction;

    if (existing != null) {
      // Pre-fill all fields when editing an existing transaction.
      final bool isWhole = existing.amount == existing.amount.truncateToDouble();
      _amountController.text = isWhole
          ? existing.amount.toInt().toString()
          : existing.amount.toStringAsFixed(2);
      _titleController.text = existing.title;
      _selectedType = existing.type;
      _selectedCategory = existing.isIncome ? null : existing.category;
      _selectedDate = DateTime(
        existing.date.year,
        existing.date.month,
        existing.date.day,
      );
    } else {
      // Default Add mode: Expense selected, first category chosen, today's date.
      final DateTime now = DateTime.now();
      _selectedType = 'expense';
      _selectedCategory = AppCategories.expenseCategories.first.name;
      _selectedDate = DateTime(now.year, now.month, now.day);
    }
  }

  @override
  void dispose() {
    // Always dispose TextEditingControllers to prevent memory leaks.
    _amountController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  /// Displays a floating error message in a SnackBar.
  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(color: AppTheme.expenseRed),
          ),
        ),
      );
  }

  /// Opens a dark-themed date picker restricted to today or earlier.
  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime initial =
        _selectedDate.isAfter(today) ? today : _selectedDate;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: today,
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  /// Validates input fields and saves the transaction scoped to currentUser.id.
  Future<void> _saveTransaction() async {
    if (_isSaving) return;

    final double? amount = double.tryParse(_amountController.text.trim());
    final String title = _titleController.text.trim();

    if (amount == null || amount <= 0) {
      _showError('Please enter an amount greater than 0.');
      return;
    }

    if (title.isEmpty) {
      _showError('Please enter a title.');
      return;
    }

    if (_isExpense && (_selectedCategory == null || _selectedCategory!.isEmpty)) {
      _showError('Please select a category.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final TransactionModel model = TransactionModel(
      id: widget.transaction?.id,
      title: title,
      amount: amount,
      category: _isExpense
          ? _selectedCategory!
          : AppCategories.incomeCategory.name,
      type: _selectedType,
      date: _selectedDate,
      userId: widget.currentUser.id,
    );

    try {
      if (_isEditing) {
        await DatabaseHelper.instance.updateTransaction(model);
      } else {
        await DatabaseHelper.instance.insertTransaction(model);
      }

      // Check mounted before using BuildContext after an async gap.
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      _showError('Could not save transaction. Please try again.');
    }
  }

  /// Builds a concise label showing "Today, 12 Dec 2026" when applicable.
  String _formattedDateLabel() {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final String dateText = _dateFormat.format(_selectedDate);
    if (_selectedDate == today) {
      return 'Today, $dateText';
    }
    return dateText;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: Text(_isEditing ? 'Edit Kharcha' : 'Add Kharcha'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Large amount entry card with "Rs" prefix.
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Amount',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _amountController,
                      autofocus: !_isEditing,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      cursorColor: AppTheme.accent,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        prefixText: 'Rs ',
                        prefixStyle: TextStyle(
                          color: AppTheme.accent,
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                        ),
                        hintText: '0',
                        hintStyle: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 34,
                          fontWeight: FontWeight.w600,
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Expense / Income segmented toggle.
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border, width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TypeSegmentButton(
                        label: 'Expense',
                        isSelected: _isExpense,
                        onTap: () {
                          setState(() {
                            _selectedType = 'expense';
                            _selectedCategory ??=
                                AppCategories.expenseCategories.first.name;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _TypeSegmentButton(
                        label: 'Income',
                        isSelected: !_isExpense,
                        onTap: () {
                          setState(() {
                            _selectedType = 'income';
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Title input field.
              TextField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                cursorColor: AppTheme.accent,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g. Canteen lunch, Bus fare, Pocket money',
                ),
              ),
              const SizedBox(height: 20),

              // Category grid is displayed only for Expense transactions.
              if (_isExpense) ...[
                Text(
                  'Category',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: AppCategories.expenseCategories.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent: 82,
                  ),
                  itemBuilder: (BuildContext context, int index) {
                    final CategoryItem category =
                        AppCategories.expenseCategories[index];
                    final bool isSelected = _selectedCategory == category.name;

                    return Material(
                      color: isSelected
                          ? AppTheme.accent.withValues(alpha: 0.14)
                          : AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _selectedCategory = category.name;
                          });
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.accent
                                  : AppTheme.border,
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                category.icon,
                                size: 22,
                                color: isSelected
                                    ? AppTheme.accent
                                    : category.color,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                category.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppTheme.accent
                                      : AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
              ],

              // Date picker field (future dates disabled).
              Text(
                'Date',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 10),
              Material(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.border, width: 1),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          color: AppTheme.accent,
                          size: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _formattedDateLabel(),
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppTheme.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Full-width neon green Save button.
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveTransaction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor:
                        AppTheme.accent.withValues(alpha: 0.6),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.black,
                          ),
                        )
                      : Text(
                          _isEditing ? 'Update' : 'Save',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Individual option button inside the Expense / Income segmented control.
class _TypeSegmentButton extends StatelessWidget {
  const _TypeSegmentButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppTheme.accent : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.black : AppTheme.textSecondary,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}