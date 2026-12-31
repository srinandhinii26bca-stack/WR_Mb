import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/constants/app_categories.dart';
import '../models/cooking_note.dart';
import '../models/dietary_tag.dart';
import '../models/original_ingredient_entry.dart';
import '../models/saved_substitution_item.dart';
import '../models/substitution.dart';
import '../models/substitution_card_record.dart';
import 'database_schema.dart';

/// SQLite persistence layer managing normalized tables for categories,
/// original ingredients, substitute ingredients, quantities, cooking notes,
/// and favourite status.
class DatabaseHelper {
  DatabaseHelper._();

  /// Creates a helper backed by an already opened [Database] (for tests).
  DatabaseHelper.forTesting(Database db) : _database = db;

  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;
    _database = await _openAppDatabase();
    return _database!;
  }

  Future<Database> _openAppDatabase() async {
    final databasesPath = await getDatabasesPath();
    final dbPath = p.join(databasesPath, DatabaseSchema.databaseName);

    return openDatabase(
      dbPath,
      version: DatabaseSchema.databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: createSchema,
      onUpgrade: upgradeSchema,
    );
  }

  /// Safely upgrades existing databases without losing user records.
  static Future<void> upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE ${DatabaseSchema.tableSubstitutionCards} '
        'ADD COLUMN usage_count INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  /// Creates all tables, indexes, and seeds culinary categories.
  static Future<void> createSchema(Database db, int version) async {
    for (final statement in DatabaseSchema.createTableStatements) {
      await db.execute(statement);
    }
    for (final index in DatabaseSchema.createIndexStatements) {
      await db.execute(index);
    }
    final batch = db.batch();
    for (final name in DatabaseSchema.seedCategories) {
      batch.insert(DatabaseSchema.tableCategories, {
        'name': name,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }

  // ---------------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------------

  Future<List<String>> fetchCategories() async {
    final db = await database;
    final rows = await db.query(
      DatabaseSchema.tableCategories,
      orderBy: 'id ASC',
    );
    return rows.map((row) => row['name'] as String).toList();
  }

  Future<int> _ensureCategoryId(DatabaseExecutor txn, String name) async {
    final normalized = AppCategories.normalize(name);
    final existing = await txn.query(
      DatabaseSchema.tableCategories,
      columns: ['id'],
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: [normalized],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return existing.first['id'] as int;
    }
    return txn.insert(DatabaseSchema.tableCategories, {'name': normalized});
  }

  // ---------------------------------------------------------------------------
  // Structured Substitution Cards (spans 5 normalized tables)
  // ---------------------------------------------------------------------------

  Future<void> upsertSubstitutionCard(SubstitutionCardRecord card) async {
    final db = await database;
    await db.transaction((txn) async {
      final categoryId = await _ensureCategoryId(txn, card.category);
      final encodedTags = card.dietaryTags.map((t) => t.name).join(',');

      final cardData = <String, Object?>{
        'category_id': categoryId,
        'is_favorite': card.isFavorite ? 1 : 0,
        'usage_count': card.usageCount,
        'dietary_tags': encodedTags,
        'created_at': card.createdAt.toIso8601String(),
        'updated_at': card.updatedAt.toIso8601String(),
      };
      final updatedCount = await txn.update(
        DatabaseSchema.tableSubstitutionCards,
        cardData,
        where: 'id = ?',
        whereArgs: [card.id],
      );
      if (updatedCount == 0) {
        await txn.insert(DatabaseSchema.tableSubstitutionCards, {
          'id': card.id,
          ...cardData,
        });
      }

      await txn.delete(
        DatabaseSchema.tableOriginalIngredients,
        where: 'card_id = ?',
        whereArgs: [card.id],
      );
      await txn.insert(DatabaseSchema.tableOriginalIngredients, {
        'id': 'orig_${card.id}',
        'card_id': card.id,
        'name': card.originalName,
        'category_id': categoryId,
        'quantity': card.hasOriginalQuantity ? card.originalQuantity : null,
        'added_at': card.createdAt.toIso8601String(),
      });

      await txn.delete(
        DatabaseSchema.tableSubstituteIngredients,
        where: 'card_id = ?',
        whereArgs: [card.id],
      );
      for (var i = 0; i < card.substitutes.length; i++) {
        final sub = card.substitutes[i];
        await txn.insert(DatabaseSchema.tableSubstituteIngredients, {
          'card_id': card.id,
          'name': sub.name,
          'quantity': sub.hasQuantity ? sub.quantity : null,
          'sort_order': i,
        });
      }

      await txn.delete(
        DatabaseSchema.tableCookingNotes,
        where: 'card_id = ?',
        whereArgs: [card.id],
      );
      if (card.hasCookingNotes) {
        await txn.insert(DatabaseSchema.tableCookingNotes, {
          'id': 'note_${card.id}',
          'card_id': card.id,
          'ingredient_id': card.id,
          'ingredient_name': card.originalName,
          'substitution_name': card.substitutes.map((s) => s.name).join(', '),
          'experience': card.experience,
          'preparation_instructions': card.preparationInstructions,
          'taste_difference': card.tasteDifference,
          'texture_changes': card.textureChanges,
          'other_observations': card.otherObservations,
          'rating': card.rating,
          'updated_at': card.updatedAt.toIso8601String(),
        });
      }
    });
  }

  Future<List<SubstitutionCardRecord>> fetchSubstitutionCards() async {
    final db = await database;
    final cardRows = await db.rawQuery('''
      SELECT
        c.id,
        c.is_favorite,
        c.usage_count,
        c.dietary_tags,
        c.created_at,
        c.updated_at,
        cat.name AS category_name,
        o.name AS original_name,
        o.quantity AS original_quantity,
        n.experience,
        n.preparation_instructions,
        n.taste_difference,
        n.texture_changes,
        n.other_observations,
        n.rating
      FROM ${DatabaseSchema.tableSubstitutionCards} c
      INNER JOIN ${DatabaseSchema.tableCategories} cat ON cat.id = c.category_id
      LEFT JOIN ${DatabaseSchema.tableOriginalIngredients} o ON o.card_id = c.id
      LEFT JOIN ${DatabaseSchema.tableCookingNotes} n ON n.card_id = c.id
      ORDER BY c.updated_at DESC
    ''');

    if (cardRows.isEmpty) return const [];

    final subRows = await db.query(
      DatabaseSchema.tableSubstituteIngredients,
      orderBy: 'sort_order ASC, id ASC',
    );
    final subsByCardId = <String, List<SubstituteOption>>{};
    for (final row in subRows) {
      final cardId = row['card_id'] as String;
      subsByCardId
          .putIfAbsent(cardId, () => [])
          .add(
            SubstituteOption(
              name: row['name'] as String,
              quantity: row['quantity'] as String?,
            ),
          );
    }

    return cardRows.map((row) {
      final id = row['id'] as String;
      final rawTags = (row['dietary_tags'] as String? ?? '')
          .split(',')
          .where((tag) => tag.isNotEmpty)
          .map(DietaryTag.fromName)
          .whereType<DietaryTag>()
          .toList();

      return SubstitutionCardRecord(
        id: id,
        originalName: row['original_name'] as String? ?? '',
        category: row['category_name'] as String? ?? 'Other',
        originalQuantity: row['original_quantity'] as String?,
        substitutes: subsByCardId[id] ?? const [],
        experience: row['experience'] as String? ?? '',
        preparationInstructions:
            row['preparation_instructions'] as String? ?? '',
        tasteDifference: row['taste_difference'] as String? ?? '',
        textureChanges: row['texture_changes'] as String? ?? '',
        otherObservations: row['other_observations'] as String? ?? '',
        rating: row['rating'] as int?,
        dietaryTags: rawTags,
        isFavorite: (row['is_favorite'] as int? ?? 0) == 1,
        usageCount: row['usage_count'] as int? ?? 0,
        createdAt:
            DateTime.tryParse(row['created_at'] as String? ?? '') ??
            DateTime.now(),
        updatedAt:
            DateTime.tryParse(row['updated_at'] as String? ?? '') ??
            DateTime.now(),
      );
    }).toList();
  }

  Future<void> setCardFavorite(String cardId, bool isFavorite) async {
    final db = await database;
    await db.update(
      DatabaseSchema.tableSubstitutionCards,
      {'is_favorite': isFavorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [cardId],
    );
  }

  Future<void> incrementCardUsage(String cardId) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE ${DatabaseSchema.tableSubstitutionCards} '
      'SET usage_count = usage_count + 1 WHERE id = ?',
      [cardId],
    );
  }

  Future<void> deleteSubstitutionCard(String cardId) async {
    final db = await database;
    await db.delete(
      DatabaseSchema.tableSubstitutionCards,
      where: 'id = ?',
      whereArgs: [cardId],
    );
  }

  // ---------------------------------------------------------------------------
  // Standalone Original Ingredients (card_id IS NULL)
  // ---------------------------------------------------------------------------

  Future<void> insertOriginalIngredient(OriginalIngredientEntry entry) async {
    final db = await database;
    await db.transaction((txn) async {
      final categoryId = await _ensureCategoryId(txn, entry.category);
      await txn.insert(DatabaseSchema.tableOriginalIngredients, {
        'id': entry.id,
        'card_id': null,
        'name': entry.name,
        'category_id': categoryId,
        'quantity': entry.hasQuantity ? entry.quantity : null,
        'added_at': entry.addedAt.toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<List<OriginalIngredientEntry>> fetchOriginalIngredients() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT o.id, o.name, cat.name AS category_name, o.quantity, o.added_at
      FROM ${DatabaseSchema.tableOriginalIngredients} o
      INNER JOIN ${DatabaseSchema.tableCategories} cat ON cat.id = o.category_id
      WHERE o.card_id IS NULL
      ORDER BY o.added_at DESC
    ''');
    return rows
        .map(
          (row) => OriginalIngredientEntry(
            id: row['id'] as String,
            name: row['name'] as String,
            category: row['category_name'] as String,
            quantity: row['quantity'] as String?,
            addedAt:
                DateTime.tryParse(row['added_at'] as String? ?? '') ??
                DateTime.now(),
          ),
        )
        .toList();
  }

  Future<void> deleteOriginalIngredient(String id) async {
    final db = await database;
    await db.delete(
      DatabaseSchema.tableOriginalIngredients,
      where: 'id = ? AND card_id IS NULL',
      whereArgs: [id],
    );
  }

  // ---------------------------------------------------------------------------
  // Standalone Cooking Notes (card_id IS NULL)
  // ---------------------------------------------------------------------------

  Future<void> upsertCookingNote(CookingNote note) async {
    final db = await database;
    await db.insert(DatabaseSchema.tableCookingNotes, {
      'id': note.id,
      'card_id': null,
      'ingredient_id': note.ingredientId,
      'ingredient_name': note.ingredientName,
      'substitution_name': note.substitutionName,
      'experience': note.experience,
      'preparation_instructions': note.preparationInstructions,
      'taste_difference': note.tasteDifference,
      'texture_changes': note.textureChanges,
      'other_observations': note.otherObservations,
      'rating': note.rating,
      'updated_at': note.updatedAt.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<CookingNote>> fetchCookingNotes() async {
    final db = await database;
    final rows = await db.query(
      DatabaseSchema.tableCookingNotes,
      where: 'card_id IS NULL',
      orderBy: 'updated_at DESC',
    );
    return rows
        .map(
          (row) => CookingNote(
            id: row['id'] as String,
            ingredientId: row['ingredient_id'] as String? ?? '',
            ingredientName: row['ingredient_name'] as String? ?? '',
            substitutionName: row['substitution_name'] as String? ?? '',
            experience: row['experience'] as String? ?? '',
            preparationInstructions:
                row['preparation_instructions'] as String? ?? '',
            tasteDifference: row['taste_difference'] as String? ?? '',
            textureChanges: row['texture_changes'] as String? ?? '',
            otherObservations: row['other_observations'] as String? ?? '',
            rating: row['rating'] as int?,
            updatedAt:
                DateTime.tryParse(row['updated_at'] as String? ?? '') ??
                DateTime.now(),
          ),
        )
        .toList();
  }

  Future<void> deleteCookingNote(String id) async {
    final db = await database;
    await db.delete(
      DatabaseSchema.tableCookingNotes,
      where: 'id = ? AND card_id IS NULL',
      whereArgs: [id],
    );
  }

  // ---------------------------------------------------------------------------
  // Custom Quick Substitutions
  // ---------------------------------------------------------------------------

  Future<void> upsertCustomSubstitution(
    SavedSubstitutionItem item, {
    bool isFavorite = false,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final categoryId = await _ensureCategoryId(txn, item.category);
      await txn.insert(DatabaseSchema.tableCustomSubstitutions, {
        'id': item.substitution.id,
        'ingredient_id': item.ingredientId,
        'ingredient_name': item.ingredientName,
        'category_id': categoryId,
        'default_unit': item.defaultUnit,
        'substitute_name': item.substitution.name,
        'replacement_quantity': item.substitution.ratio,
        'best_for': item.substitution.bestFor,
        'notes': item.substitution.notes,
        'dietary_tags': item.substitution.dietaryTags
            .map((tag) => tag.name)
            .join(','),
        'confidence': item.substitution.confidence,
        'is_favorite': isFavorite ? 1 : 0,
        'saved_at': item.savedAt.toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<List<SavedSubstitutionItem>> fetchCustomSubstitutions() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT s.*, cat.name AS category_name
      FROM ${DatabaseSchema.tableCustomSubstitutions} s
      INNER JOIN ${DatabaseSchema.tableCategories} cat ON cat.id = s.category_id
      ORDER BY s.saved_at DESC
    ''');
    return rows.map((row) {
      final rawTags = (row['dietary_tags'] as String? ?? '')
          .split(',')
          .where((tag) => tag.isNotEmpty)
          .map(DietaryTag.fromName)
          .whereType<DietaryTag>()
          .toList();
      final savedAt =
          DateTime.tryParse(row['saved_at'] as String? ?? '') ?? DateTime.now();

      return SavedSubstitutionItem(
        ingredientId: row['ingredient_id'] as String,
        ingredientName: row['ingredient_name'] as String,
        category: row['category_name'] as String,
        defaultUnit: row['default_unit'] as String,
        substitution: Substitution(
          id: row['id'] as String,
          name: row['substitute_name'] as String,
          ratio: row['replacement_quantity'] as String,
          bestFor: row['best_for'] as String? ?? '',
          notes: row['notes'] as String? ?? '',
          dietaryTags: rawTags,
          confidence: row['confidence'] as String? ?? 'Medium',
          isCustom: true,
          addedAt: savedAt,
        ),
        savedAt: savedAt,
      );
    }).toList();
  }

  Future<void> deleteCustomSubstitution(String substitutionId) async {
    final db = await database;
    await db.delete(
      DatabaseSchema.tableCustomSubstitutions,
      where: 'id = ?',
      whereArgs: [substitutionId],
    );
  }

  // ---------------------------------------------------------------------------
  // Favourite Keys (for built-in catalog ingredients & substitutions)
  // ---------------------------------------------------------------------------

  Future<Set<String>> fetchFavoriteKeysByType(String itemType) async {
    final db = await database;
    final rows = await db.query(
      DatabaseSchema.tableFavoriteItems,
      columns: ['item_key'],
      where: 'item_type = ?',
      whereArgs: [itemType],
    );
    return rows.map((row) => row['item_key'] as String).toSet();
  }

  Future<void> setFavoriteItem({
    required String itemKey,
    required String itemType,
    required bool isFavorite,
  }) async {
    final db = await database;
    if (isFavorite) {
      await db.insert(DatabaseSchema.tableFavoriteItems, {
        'item_key': itemKey,
        'item_type': itemType,
        'created_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await db.delete(
        DatabaseSchema.tableFavoriteItems,
        where: 'item_key = ? AND item_type = ?',
        whereArgs: [itemKey, itemType],
      );
    }

    // Keep custom_substitutions.is_favorite in sync with favorite_items.
    if (itemType == 'substitution') {
      final parts = itemKey.split('::');
      if (parts.length == 2) {
        await db.update(
          DatabaseSchema.tableCustomSubstitutions,
          {'is_favorite': isFavorite ? 1 : 0},
          where: 'id = ?',
          whereArgs: [parts[1]],
        );
      }
    }
  }

  /// Counts total records stored across all user tables for Settings overview.
  Future<int> countTotalRecords() async {
    final db = await database;
    final results = await db.rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM ${DatabaseSchema.tableSubstitutionCards}) +
        (SELECT COUNT(*) FROM ${DatabaseSchema.tableOriginalIngredients} WHERE card_id IS NULL) +
        (SELECT COUNT(*) FROM ${DatabaseSchema.tableCookingNotes} WHERE card_id IS NULL) +
        (SELECT COUNT(*) FROM ${DatabaseSchema.tableCustomSubstitutions}) AS total
    ''');
    return (results.first['total'] as int?) ?? 0;
  }
}
