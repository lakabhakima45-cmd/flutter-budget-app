import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Accès à la base SQLite, enregistrée sur l'appareil.
class BudgetDatabase {
  BudgetDatabase._();
  static final BudgetDatabase instance = BudgetDatabase._();

  Future<Database>? _db;
  Future<Database> get _database => _db ??= _open();

  Future<Database> _open() async {
    final file =
        kIsWeb ? 'budget.db' : p.join(await getDatabasesPath(), 'budget.db');
    return openDatabase(file, version: 1, onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE operations (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          cents INTEGER NOT NULL CHECK (cents > 0),
          is_income INTEGER NOT NULL,
          category TEXT NOT NULL,
          date TEXT NOT NULL
        )
      ''');
      await db.execute('CREATE INDEX idx_operations_date ON operations (date)');
      await db.execute('''
        CREATE TABLE budgets (
          month TEXT PRIMARY KEY,
          cents INTEGER NOT NULL
        )
      ''');
    });
  }

  Future<List<Operation>> operationsOf(DateTime month) async {
    final db = await _database;
    final rows = await db.query(
      'operations',
      where: 'date LIKE ?',
      whereArgs: ['${monthKey(month)}-%'],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Operation.fromMap).toList();
  }

  /// Ajoute l'opération, ou la met à jour si elle existe déjà.
  Future<void> save(Operation op) async {
    final db = await _database;
    await db.insert('operations', op.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> delete(int id) async {
    final db = await _database;
    await db.delete('operations', where: 'id = ?', whereArgs: [id]);
  }

  /// Budget du mois. Sans budget propre, on reprend le dernier défini avant.
  /// Renvoie 0 si aucun budget n'existe.
  Future<int> budgetOf(DateTime month) async {
    final db = await _database;
    final rows = await db.query(
      'budgets',
      where: 'month <= ?',
      whereArgs: [monthKey(month)],
      orderBy: 'month DESC',
      limit: 1,
    );
    return rows.isEmpty ? 0 : rows.first['cents'] as int;
  }

  Future<void> setBudget(DateTime month, int cents) async {
    final db = await _database;
    await db.insert('budgets', {'month': monthKey(month), 'cents': cents},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
