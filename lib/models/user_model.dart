/// Represents a registered local user account (without exposing hashes).
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.monthlyBudget = 0,
    this.securityQuestion,
  });

  final int id;
  final String name;
  final String email;

  /// Monthly spending limit in Rs (0 means no budget set yet).
  final double monthlyBudget;

  /// Selected recovery question used for local forgot-password resets.
  final String? securityQuestion;

  /// Returns up to 2 uppercase initials for the circular profile avatar.
  String get initials {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Creates a UserModel from a SQLite row Map.
  factory UserModel.fromMap(Map<String, dynamic> map) {
    final dynamic rawBudget = map['monthly_budget'];
    return UserModel(
      id: map['id'] as int,
      name: map['name'] as String,
      email: map['email'] as String,
      monthlyBudget: rawBudget == null ? 0 : (rawBudget as num).toDouble(),
      securityQuestion: map['security_question'] as String?,
    );
  }

  /// Converts public user fields to a Map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'email': email,
      'monthly_budget': monthlyBudget,
      'security_question': securityQuestion,
    };
  }

  /// Returns a copy with updated fields (used after profile/budget edits).
  UserModel copyWith({
    int? id,
    String? name,
    String? email,
    double? monthlyBudget,
    String? securityQuestion,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      securityQuestion: securityQuestion ?? this.securityQuestion,
    );
  }
}