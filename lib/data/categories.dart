import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Metadata for a transaction category (display name, icon, and color).
class CategoryItem {
  const CategoryItem({
    required this.name,
    required this.icon,
    required this.color,
  });

  final String name;
  final IconData icon;
  final Color color;
}

/// Fixed category definitions used across forms, lists, and charts.
class AppCategories {
  AppCategories._();

  // Dedicated category used for all income entries.
  static const CategoryItem incomeCategory = CategoryItem(
    name: 'Income',
    icon: Icons.trending_up,
    color: AppTheme.accent,
  );

  // Exactly 6 fixed expense categories with distinct Material icons and colors.
  static const List<CategoryItem> expenseCategories = <CategoryItem>[
    CategoryItem(
      name: 'Food',
      icon: Icons.restaurant,
      color: Colors.orange,
    ),
    CategoryItem(
      name: 'Transport',
      icon: Icons.directions_bus,
      color: Colors.blue,
    ),
    CategoryItem(
      name: 'Education',
      icon: Icons.school,
      color: Color(0xFF8B5CF6),
    ),
    CategoryItem(
      name: 'Mobile',
      icon: Icons.smartphone,
      color: Colors.teal,
    ),
    CategoryItem(
      name: 'Shopping',
      icon: Icons.shopping_bag,
      color: Colors.pink,
    ),
    CategoryItem(
      name: 'Other',
      icon: Icons.category,
      color: Colors.grey,
    ),
  ];

  /// Looks up a category by name; falls back to Other if unrecognized.
  static CategoryItem getByName(String name) {
    if (name == incomeCategory.name) {
      return incomeCategory;
    }
    for (final CategoryItem item in expenseCategories) {
      if (item.name == name) {
        return item;
      }
    }
    return expenseCategories.last;
  }
}