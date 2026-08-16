import 'package:uuid/uuid.dart';
import 'package:sqflite/sqflite.dart';
import '../../../../core/database/database_service.dart';
import '../../domain/entities/category.dart';

class CategoryRepository {
  final DatabaseService _db;

  CategoryRepository(this._db);

  Future<List<Category>> getAll() async {
    final db = await _db.database;
    final maps = await db.query(categoriesTable, orderBy: 'sortOrder ASC');
    return maps.map(Category.fromMap).toList();
  }

  Future<Category?> getById(String id) async {
    final db = await _db.database;
    final maps = await db.query(categoriesTable, where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Category.fromMap(maps.first);
  }

  Future<Category> create(String name, {int colorIndex = 0}) async {
    final db = await _db.database;
    final category = Category(
      id: const Uuid().v4(),
      name: name,
      colorIndex: colorIndex,
      createdAt: DateTime.now(),
    );
    await db.insert(categoriesTable, category.toMap());
    return category;
  }

  Future<void> update(Category category) async {
    final db = await _db.database;
    await db.update(
      categoriesTable,
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;

    // Prevent deletion of default categories
    final category = await getById(id);
    if (category != null && category.isDefault) {
      throw Exception('Cannot delete a default category');
    }

    // Prevent deletion if any activities reference this category (including archived)
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $activitiesTable WHERE categoryId = ?',
      [id],
    );
    final count = Sqflite.firstIntValue(result) ?? 0;
    if (count > 0) {
      throw Exception('Cannot delete: $count ${count == 1 ? 'activity' : 'activities'} reference this category');
    }

    await db.delete(categoriesTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getActivityCount(String categoryId) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $activitiesTable WHERE categoryId = ? AND isArchived = 0',
      [categoryId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
