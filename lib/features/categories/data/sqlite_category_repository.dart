import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/database/database_helper.dart';
import '../../../core/storage/database/tables/category_table.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';

class SqliteCategoryRepository implements CategoryRepository {
  SqliteCategoryRepository(this._databaseHelper);

  final DatabaseHelper _databaseHelper;
  static const Uuid _uuid = Uuid();

  @override
  Future<List<Category>> getCategories({CategoryType? type}) async {
    final database = await _databaseHelper.db;
    final rows = await database.query(
      CategoryTable.tableName,
      where: type == null ? null : '${CategoryTable.type} = ?',
      whereArgs: type == null ? null : [type.storageValue],
      orderBy:
          '${CategoryTable.type}, ${CategoryTable.isSystem} DESC, '
          '${CategoryTable.nameEn} COLLATE NOCASE',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<Category?> getCategoryById(String id) async {
    final database = await _databaseHelper.db;
    final rows = await database.query(
      CategoryTable.tableName,
      where: '${CategoryTable.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.single);
  }

  @override
  Future<void> createCategory(Category category) async {
    final nameFa = category.nameFa.trim();
    final nameEn = category.nameEn.trim();
    _validateNames(nameFa, nameEn);
    final database = await _databaseHelper.db;
    try {
      await database.transaction((txn) async {
        await _ensureUnique(txn, nameFa, nameEn, category.type);
        await txn.insert(CategoryTable.tableName, {
          CategoryTable.id: _uuid.v4(),
          CategoryTable.nameFa: nameFa,
          CategoryTable.nameEn: nameEn,
          CategoryTable.type: category.type.storageValue,
          CategoryTable.isSystem: 0,
          CategoryTable.isArchived: 0,
          CategoryTable.createdAt: DateTime.now().toUtc().toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.abort);
      });
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const CategoryNameConflictException();
      }
      rethrow;
    }
  }

  @override
  Future<void> updateCategory({
    required String id,
    required String nameFa,
    required String nameEn,
    required CategoryType type,
  }) async {
    final normalizedFa = nameFa.trim();
    final normalizedEn = nameEn.trim();
    _validateNames(normalizedFa, normalizedEn);
    final database = await _databaseHelper.db;
    try {
      await database.transaction((txn) async {
        final rows = await txn.query(
          CategoryTable.tableName,
          columns: [CategoryTable.isSystem, CategoryTable.isArchived],
          where: '${CategoryTable.id} = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (rows.isEmpty ||
            rows.single[CategoryTable.isSystem] == 1 ||
            rows.single[CategoryTable.isArchived] == 1) {
          throw const CategoryUnavailableException();
        }
        await _ensureUnique(
          txn,
          normalizedFa,
          normalizedEn,
          type,
          excludingId: id,
        );
        final updated = await txn.update(
          CategoryTable.tableName,
          {
            CategoryTable.nameFa: normalizedFa,
            CategoryTable.nameEn: normalizedEn,
            CategoryTable.type: type.storageValue,
          },
          where:
              '${CategoryTable.id} = ? AND ${CategoryTable.isSystem} = 0 '
              'AND ${CategoryTable.isArchived} = 0',
          whereArgs: [id],
        );
        if (updated != 1) throw const CategoryUnavailableException();
      });
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const CategoryNameConflictException();
      }
      rethrow;
    }
  }

  @override
  Future<void> archiveCategory(String id) async {
    final database = await _databaseHelper.db;
    final updated = await database.update(
      CategoryTable.tableName,
      {CategoryTable.isArchived: 1},
      where:
          '${CategoryTable.id} = ? AND ${CategoryTable.isSystem} = 0 '
          'AND ${CategoryTable.isArchived} = 0',
      whereArgs: [id],
    );
    if (updated != 1) throw const CategoryUnavailableException();
  }

  Future<void> _ensureUnique(
    DatabaseExecutor database,
    String nameFa,
    String nameEn,
    CategoryType type, {
    String? excludingId,
  }) async {
    final rows = await database.query(
      CategoryTable.tableName,
      columns: [CategoryTable.id, CategoryTable.nameFa, CategoryTable.nameEn],
      where:
          '${CategoryTable.type} = ? AND ${CategoryTable.isSystem} = 0'
          ' AND ${CategoryTable.isArchived} = 0',
      whereArgs: [type.storageValue],
    );
    final normalizedFa = _normalize(nameFa);
    final normalizedEn = _normalize(nameEn);
    if (rows.any((row) {
      if (row[CategoryTable.id] == excludingId) return false;
      return _normalize(row[CategoryTable.nameFa]! as String) == normalizedFa ||
          _normalize(row[CategoryTable.nameEn]! as String) == normalizedEn;
    })) {
      throw const CategoryNameConflictException();
    }
  }

  String _normalize(String value) => value.trim().toLowerCase();

  void _validateNames(String nameFa, String nameEn) {
    if (nameFa.isEmpty || nameEn.isEmpty) {
      throw ArgumentError('Category names must not be empty.');
    }
  }

  Category _fromRow(Map<String, Object?> row) => Category(
    id: row[CategoryTable.id]! as String,
    nameFa: row[CategoryTable.nameFa]! as String,
    nameEn: row[CategoryTable.nameEn]! as String,
    type: CategoryType.fromStorage(row[CategoryTable.type]! as String),
    isSystem: row[CategoryTable.isSystem] == 1,
    isArchived: row[CategoryTable.isArchived] == 1,
  );
}
