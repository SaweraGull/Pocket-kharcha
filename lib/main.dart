import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'db/database_helper.dart';
import 'models/transaction_model.dart';
import 'models/user_model.dart';
import 'screens/add_edit_screen.dart';
import 'screens/all_transactions_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/stats_screen.dart';
import 'theme/app_theme.dart';

void main() {
  // Ensure Flutter bindings are initialized before platform channels.
  WidgetsFlutterBinding.ensureInitialized();

  // Match system bars to the matte dark app background.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const PocketKharchaApp());
}

class PocketKharchaApp extends StatelessWidget {
  const PocketKharchaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pocket Kharcha',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      // App always starts on SplashScreen, which routes to Home or Login.
      home: const SplashScreen(),
    );
  }
}

/// Root shell managing the 3 bottom tabs, center-docked FAB,
/// live user state (name & budget), and shared per-user FutureBuilder data.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.currentUser,
  });

  final UserModel currentUser;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Current bottom navigation tab index: 0 = Home, 1 = Stats, 2 = All.
  int _currentIndex = 0;

  // Kept in state so name/budget edits immediately reflect across all tabs.
  late UserModel _currentUser;

  // Holds the active per-user SQLite fetch future.
  late Future<List<TransactionModel>> _transactionsFuture;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.currentUser;
    _transactionsFuture =
        DatabaseHelper.instance.getAllTransactions(_currentUser.id);
  }

  /// Updates the active user in state when name or monthly budget changes.
  void _handleUserUpdated(UserModel updatedUser) {
    if (!mounted) return;
    setState(() {
      _currentUser = updatedUser;
    });
  }

  /// Re-queries SQLite for both user profile and transactions.
  Future<void> _refreshAll() async {
    final UserModel? freshUser =
        await DatabaseHelper.instance.getUserById(_currentUser.id);
    if (!mounted) return;
    setState(() {
      if (freshUser != null) {
        _currentUser = freshUser;
      }
      _transactionsFuture =
          DatabaseHelper.instance.getAllTransactions(_currentUser.id);
    });
    await _transactionsFuture;
  }

  /// Switches the active bottom navigation tab.
  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  /// Opens the Add/Edit screen for the logged-in user and reloads on save.
  Future<void> _openAddEdit({TransactionModel? transaction}) async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => AddEditScreen(
          currentUser: _currentUser,
          transaction: transaction,
        ),
      ),
    );

    if (saved == true && mounted) {
      await _refreshAll();
    }
  }

  /// Opens the Profile screen with live user state and transaction count.
  void _openProfile(int transactionCount) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => ProfileScreen(
          currentUser: _currentUser,
          transactionCount: transactionCount,
          onUserUpdated: _handleUserUpdated,
        ),
      ),
    );
  }

  /// Deletes a transaction owned by the logged-in user and refreshes all tabs.
  Future<void> _deleteTransaction(int id) async {
    await DatabaseHelper.instance.deleteTransaction(id, _currentUser.id);
    if (mounted) {
      await _refreshAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: false,
      body: FutureBuilder<List<TransactionModel>>(
        future: _transactionsFuture,
        builder: (
          BuildContext context,
          AsyncSnapshot<List<TransactionModel>> snapshot,
        ) {
          // Show loading spinner on initial fetch before any data arrives.
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.accent),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: AppTheme.expenseRed,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Could not load transactions.',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _refreshAll,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accent,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final List<TransactionModel> transactions =
              snapshot.data ?? <TransactionModel>[];

          // IndexedStack preserves scroll/filter state while passing fresh user data.
          return IndexedStack(
            index: _currentIndex,
            children: [
              HomeScreen(
                currentUser: _currentUser,
                transactions: transactions,
                onRefresh: _refreshAll,
                onSeeAll: () => _switchTab(2),
                onAddTap: () => _openAddEdit(),
                onEditTap: (TransactionModel tx) =>
                    _openAddEdit(transaction: tx),
                onProfileTap: () => _openProfile(transactions.length),
                onUserUpdated: _handleUserUpdated,
              ),
              StatsScreen(
                currentUser: _currentUser,
                transactions: transactions,
                onRefresh: _refreshAll,
              ),
              AllTransactionsScreen(
                currentUser: _currentUser,
                transactions: transactions,
                onRefresh: _refreshAll,
                onEditTap: (TransactionModel tx) =>
                    _openAddEdit(transaction: tx),
                onDelete: _deleteTransaction,
              ),
            ],
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddEdit(),
        backgroundColor: AppTheme.accent,
        foregroundColor: Colors.black,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const CircleBorder(),
        tooltip: 'Add Transaction',
        child: const Icon(Icons.add, size: 28),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  /// Builds the matte dark BottomAppBar with 3 tabs: Home, Stats, All.
  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppTheme.border, width: 1),
        ),
      ),
      child: BottomAppBar(
        color: AppTheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        height: 82,
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        child: Row(
          children: [
            _NavItem(
              icon: Icons.home_rounded,
              label: 'Home',
              isActive: _currentIndex == 0,
              onTap: () => _switchTab(0),
            ),
            // Center tab sits cleanly below the docked FAB notch.
            _NavItem(
              icon: Icons.pie_chart_rounded,
              label: 'Stats',
              isActive: _currentIndex == 1,
              isCenterUnderFab: true,
              onTap: () => _switchTab(1),
            ),
            _NavItem(
              icon: Icons.receipt_long_rounded,
              label: 'All',
              isActive: _currentIndex == 2,
              onTap: () => _switchTab(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.isCenterUnderFab = false,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final bool isCenterUnderFab;

  @override
  Widget build(BuildContext context) {
    final Color color = isActive ? AppTheme.accent : AppTheme.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(
                icon,
                color: color,
                size: isCenterUnderFab ? 20 : 22,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  height: 1.1,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}