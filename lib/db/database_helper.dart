import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/transaction_model.dart';
import '../models/user_model.dart';

/// Singleton helper managing local SQLite users, auth hashing,
/// security-question recovery, schema migrations, and per-user transactions.
class DatabaseHelper {
  DatabaseHelper._init();

  static final DatabaseHelper instance = DatabaseHelper._init();

  /// SharedPreferences key storing the currently logged-in user's ID.
  static const String sessionUserIdKey = 'logged_in_user_id';

  static const String _databaseName = 'pocket_kharcha.db';
  // Bumped from 2 -> 3 for monthly_budget and security question recovery columns.
  static const int _databaseVersion = 3;
  static const String _tableName = 'transactions';
  static const String _usersTable = 'users';

  Database? _database;

  /// Returns the open database instance, creating or migrating it on first access.
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  /// Resolves the platform database path and opens the SQLite file.
  Future<Database> _initDatabase() async {
    final String dbPath = await getDatabasesPath();
    final String fullPath = join(dbPath, _databaseName);

    return openDatabase(
      fullPath,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Creates both users and transactions tables on a fresh install.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_usersTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        email TEXT UNIQUE,
        password_hash TEXT,
        created_at TEXT,
        monthly_budget REAL DEFAULT 0,
        security_question TEXT,
        security_answer_hash TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE $_tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        amount REAL,
        category TEXT,
        type TEXT,
        date TEXT,
        user_id INTEGER
      )
    ''');
  }

  /// Adds a column only if it does not already exist (prevents duplicate-column crashes).
  Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String columnName,
    String columnDefinition,
  ) async {
    final List<Map<String, dynamic>> columns =
        await db.rawQuery('PRAGMA table_info($table)');
    final bool exists = columns.any(
      (Map<String, dynamic> col) => col['name'] == columnName,
    );
    if (!exists) {
      await db.execute(
        'ALTER TABLE $table ADD COLUMN $columnName $columnDefinition',
      );
    }
  }

  /// Safely migrates older v1/v2 databases up to v3 without losing existing rows.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $_usersTable (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT,
          email TEXT UNIQUE,
          password_hash TEXT,
          created_at TEXT,
          monthly_budget REAL DEFAULT 0,
          security_question TEXT,
          security_answer_hash TEXT
        )
      ''');

      await _addColumnIfMissing(db, _tableName, 'user_id', 'INTEGER');
    }

    if (oldVersion < 3) {
      await _addColumnIfMissing(
        db,
        _usersTable,
        'monthly_budget',
        'REAL DEFAULT 0',
      );
      await _addColumnIfMissing(
        db,
        _usersTable,
        'security_question',
        'TEXT',
      );
      await _addColumnIfMissing(
        db,
        _usersTable,
        'security_answer_hash',
        'TEXT',
      );
    }
  }

  /// Hashes a plain-text password using SHA-256 before storing or comparing.
  String hashPassword(String password) {
    final List<int> bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  /// Normalizes (trim + lowercase) and SHA-256 hashes a security question answer.
  String hashSecurityAnswer(String answer) {
    return hashPassword(answer.trim().toLowerCase());
  }

  /// Registers a new user account with hashed password and security answer.
  /// Returns null if the email is already registered (case-insensitive check).
  Future<UserModel?> registerUser({
    required String name,
    required String email,
    required String password,
    required String securityQuestion,
    required String securityAnswer,
  }) async {
    final Database db = await database;
    final String cleanName = name.trim();
    final String cleanEmail = email.trim().toLowerCase();

    final List<Map<String, dynamic>> existing = await db.query(
      _usersTable,
      columns: <String>['id'],
      where: 'LOWER(email) = ?',
      whereArgs: <Object?>[cleanEmail],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return null;
    }

    try {
      final int id = await db.insert(_usersTable, <String, dynamic>{
        'name': cleanName,
        'email': cleanEmail,
        'password_hash': hashPassword(password),
        'created_at': DateTime.now().toIso8601String(),
        'monthly_budget': 0,
        'security_question': securityQuestion,
        'security_answer_hash': hashSecurityAnswer(securityAnswer),
      });
      return UserModel(
        id: id,
        name: cleanName,
        email: cleanEmail,
        monthlyBudget: 0,
        securityQuestion: securityQuestion,
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        return null;
      }
      rethrow;
    }
  }

  /// Verifies email + SHA-256 password hash against the local users table.
  Future<UserModel?> loginUser({
    required String email,
    required String password,
  }) async {
    final Database db = await database;
    final String cleanEmail = email.trim().toLowerCase();
    final String hashed = hashPassword(password);

    final List<Map<String, dynamic>> rows = await db.query(
      _usersTable,
      columns: <String>[
        'id',
        'name',
        'email',
        'monthly_budget',
        'security_question',
      ],
      where: 'LOWER(email) = ? AND password_hash = ?',
      whereArgs: <Object?>[cleanEmail, hashed],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }
    return UserModel.fromMap(rows.first);
  }

  /// Fetches a user profile by ID (used on app startup to restore the session).
  Future<UserModel?> getUserById(int id) async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      _usersTable,
      columns: <String>[
        'id',
        'name',
        'email',
        'monthly_budget',
        'security_question',
      ],
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return UserModel.fromMap(rows.first);
  }

  /// Updates the monthly budget for a specific user account.
  Future<void> updateMonthlyBudget({
    required int userId,
    required double budget,
  }) async {
    final Database db = await database;
    await db.update(
      _usersTable,
      <String, dynamic>{'monthly_budget': budget},
      where: 'id = ?',
      whereArgs: <Object?>[userId],
    );
  }

  /// Updates the display name for a specific user account.
  Future<void> updateUserName({
    required int userId,
    required String name,
  }) async {
    final Database db = await database;
    await db.update(
      _usersTable,
      <String, dynamic>{'name': name.trim()},
      where: 'id = ?',
      whereArgs: <Object?>[userId],
    );
  }

  /// Verifies the current password hash before updating to a new password hash.
  /// Returns false if the current password does not match.
  Future<bool> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final Database db = await database;
    final String currentHash = hashPassword(currentPassword);

    final List<Map<String, dynamic>> rows = await db.query(
      _usersTable,
      columns: <String>['id'],
      where: 'id = ? AND password_hash = ?',
      whereArgs: <Object?>[userId, currentHash],
      limit: 1,
    );

    if (rows.isEmpty) {
      return false;
    }

    await db.update(
      _usersTable,
      <String, dynamic>{'password_hash': hashPassword(newPassword)},
      where: 'id = ?',
      whereArgs: <Object?>[userId],
    );
    return true;
  }

  /// Looks up a user's saved security question by email.
  /// Returns null if no account exists; empty string if no question was saved.
  Future<String?> getSecurityQuestionByEmail(String email) async {
    final Database db = await database;
    final String cleanEmail = email.trim().toLowerCase();

    final List<Map<String, dynamic>> rows = await db.query(
      _usersTable,
      columns: <String>['security_question'],
      where: 'LOWER(email) = ?',
      whereArgs: <Object?>[cleanEmail],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }
    return (rows.first['security_question'] as String?) ?? '';
  }

  /// Verifies the hashed security answer (case-insensitive) and resets the password.
  /// Returns true on success; false if email or answer does not match.
  Future<bool> verifySecurityAnswerAndResetPassword({
    required String email,
    required String answer,
    required String newPassword,
  }) async {
    final Database db = await database;
    final String cleanEmail = email.trim().toLowerCase();
    final String answerHash = hashSecurityAnswer(answer);

    final List<Map<String, dynamic>> rows = await db.query(
      _usersTable,
      columns: <String>['id'],
      where: 'LOWER(email) = ? AND security_answer_hash = ?',
      whereArgs: <Object?>[cleanEmail, answerHash],
      limit: 1,
    );

    if (rows.isEmpty) {
      return false;
    }

    final int userId = rows.first['id'] as int;
    await db.update(
      _usersTable,
      <String, dynamic>{'password_hash': hashPassword(newPassword)},
      where: 'id = ?',
      whereArgs: <Object?>[userId],
    );
    return true;
  }

  /// Verifies the password and permanently deletes the user and all their transactions.
  /// Returns false if the password is incorrect.
  Future<bool> deleteAccount({
    required int userId,
    required String password,
  }) async {
    final Database db = await database;
    final String hashed = hashPassword(password);

    final List<Map<String, dynamic>> rows = await db.query(
      _usersTable,
      columns: <String>['id'],
      where: 'id = ? AND password_hash = ?',
      whereArgs: <Object?>[userId, hashed],
      limit: 1,
    );

    if (rows.isEmpty) {
      return false;
    }

    await db.transaction((Transaction txn) async {
      await txn.delete(
        _tableName,
        where: 'user_id = ?',
        whereArgs: <Object?>[userId],
      );
      await txn.delete(
        _usersTable,
        where: 'id = ?',
        whereArgs: <Object?>[userId],
      );
    });
    return true;
  }

  /// Inserts a new transaction scoped to the owning user_id.
  Future<int> insertTransaction(TransactionModel transaction) async {
    final Database db = await database;
    return db.insert(_tableName, transaction.toMap());
  }

  /// Fetches ONLY the logged-in user's transactions, ordered newest first.
  Future<List<TransactionModel>> getAllTransactions(int userId) async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      _tableName,
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  /// Updates an existing transaction only if it belongs to the logged-in user.
  Future<int> updateTransaction(TransactionModel transaction) async {
    final Database db = await database;
    return db.update(
      _tableName,
      transaction.toMap(),
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[transaction.id, transaction.userId],
    );
  }

  /// Deletes a transaction only if it belongs to the logged-in user.
  Future<int> deleteTransaction(int id, int userId) async {
    final Database db = await database;
    return db.delete(
      _tableName,
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[id, userId],
    );
  }
}