/// Represents a single income or expense entry stored in SQLite.
class TransactionModel {
  const TransactionModel({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.type,
    required this.date,
    this.userId,
  });

  final int? id;
  final String title;
  final double amount;
  final String category;

  /// Must be either 'income' or 'expense'.
  final String type;
  final DateTime date;

  /// Foreign key linking this transaction to its owning user account.
  final int? userId;

  /// Convenience getter to check if this record is an income entry.
  bool get isIncome => type == 'income';

  /// Converts this model to a Map suitable for sqflite insert/update.
  Map<String, dynamic> toMap() {
    final Map<String, dynamic> map = <String, dynamic>{
      'title': title,
      'amount': amount,
      'category': category,
      'type': type,
      // Store dates in ISO 8601 format so SQLite sorts them chronologically.
      'date': date.toIso8601String(),
      'user_id': userId,
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  /// Creates a TransactionModel from a SQLite row Map.
  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as int?,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      type: map['type'] as String,
      date: DateTime.parse(map['date'] as String),
      userId: map['user_id'] as int?,
    );
  }

  /// Returns a copy with selected fields replaced (used when editing).
  TransactionModel copyWith({
    int? id,
    String? title,
    double? amount,
    String? category,
    String? type,
    DateTime? date,
    int? userId,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      type: type ?? this.type,
      date: date ?? this.date,
      userId: userId ?? this.userId,
    );
  }
}