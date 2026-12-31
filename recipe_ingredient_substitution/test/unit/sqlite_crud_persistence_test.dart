import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:recipe_ingredient_substitution/models/dietary_tag.dart';
import 'package:recipe_ingredient_substitution/models/substitution_card_record.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/services/database_helper.dart';
import 'package:recipe_ingredient_substitution/services/database_schema.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<DatabaseHelper> openDiskDb(String dbPath) async {
    final db = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: DatabaseSchema.databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: DatabaseHelper.createSchema,
      ),
    );
    return DatabaseHelper.forTesting(db);
  }

  test(
    'Full CRUD cycle persists across database close and reopen',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'recipe_sub_crud_test_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbPath = p.join(tempDir.path, 'test_recipe_substitution.db');

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      // --- SESSION 1: CREATE ---
      var db = await openDiskDb(dbPath);
      var provider = SavedProvider(storage, database: db);
      await provider.loadFromDatabase();

      final createdCard = await provider.saveSubstitutionCard(
        originalName: 'Heavy Cream',
        category: 'Dairy',
        originalQuantity: '1 cup',
        substitutes: const [
          SubstituteOption(name: 'Coconut Cream', quantity: '1 cup chilled'),
          SubstituteOption(name: 'Silken Tofu'),
        ],
        experience: 'Great in curries.',
        tasteDifference: 'Subtle coconut hint.',
        rating: 4,
        dietaryTags: const [DietaryTag.vegan, DietaryTag.dairyFree],
        isFavorite: false,
      );

      final secondCard = await provider.saveSubstitutionCard(
        originalName: 'Butter',
        category: 'Fats & Oils',
        originalQuantity: '1/2 cup',
        substitutes: const [
          SubstituteOption(name: 'Olive Oil', quantity: '3/8 cup'),
        ],
        isFavorite: true,
      );

      final customList = await provider.addMultipleCustomSubstitutions(
        ingredientName: 'Sugar',
        category: 'Sweeteners',
        defaultUnit: '1 cup',
        substitutes: const [(name: 'Honey', quantity: '3/4 cup')],
        bestFor: 'Tea and muffins',
        notes: 'Reduce liquid slightly.',
        dietaryTags: const [DietaryTag.vegetarian],
        confidence: 'High',
        markAsFavorite: false,
      );
      final customItem = customList.first;
      await provider.toggleFavoriteSubstitution(
        ingredientId: customItem.ingredientId,
        substitutionId: customItem.substitution.id,
      );

      final note = await provider.saveCookingNote(
        ingredientId: 'buttermilk',
        ingredientName: 'Buttermilk',
        substitutionName: 'Milk + Lemon',
        experience: 'Fluffy pancakes.',
        textureChanges: 'Light and airy.',
        rating: 5,
      );

      final missing = await provider.addOriginalIngredient(
        name: 'Vanilla Bean',
        category: 'Baking',
        quantity: '1 pod',
      );

      // Simulate closing the app completely
      await db.close();

      // --- SESSION 2: READ after reopen ---
      db = await openDiskDb(dbPath);
      provider = SavedProvider(storage, database: db);
      await provider.loadFromDatabase();

      expect(provider.substitutionCards, hasLength(2));
      expect(provider.originalIngredients, hasLength(1));
      expect(provider.originalIngredients.first.name, 'Vanilla Bean');
      expect(provider.cookingNotes, hasLength(1));
      expect(provider.cookingNotes.first.textureChanges, 'Light and airy.');
      expect(provider.customSubstitutions, hasLength(1));
      expect(
        provider.isSubstitutionFavorite(
          customItem.ingredientId,
          customItem.substitution.id,
        ),
        isTrue,
      );

      // Verify custom_substitutions.is_favorite stayed in sync
      final rawDb = await db.database;
      final customRow = await rawDb.query(
        DatabaseSchema.tableCustomSubstitutions,
        where: 'id = ?',
        whereArgs: [customItem.substitution.id],
      );
      expect(customRow.first['is_favorite'], 1);

      // --- UPDATE ---
      await provider.saveSubstitutionCard(
        existingId: createdCard.id,
        existingCreatedAt: createdCard.createdAt,
        originalName: 'Whipping Cream',
        category: 'Dairy',
        originalQuantity: '2 cups',
        substitutes: const [
          SubstituteOption(
            name: 'Chilled Coconut Cream',
            quantity: '2 cups whipped',
          ),
        ],
        experience: 'Whipped beautifully!',
        tasteDifference: 'Lightly tropical.',
        rating: 5,
        dietaryTags: const [DietaryTag.vegan, DietaryTag.dairyFree],
        isFavorite: true,
      );
      await provider.saveCookingNote(
        existingId: note.id,
        ingredientId: note.ingredientId,
        ingredientName: note.ingredientName,
        experience: 'Updated pancake experience.',
        rating: 5,
      );

      await db.close();

      // --- SESSION 3: VERIFY UPDATE after reopen ---
      db = await openDiskDb(dbPath);
      provider = SavedProvider(storage, database: db);
      await provider.loadFromDatabase();

      final updated = provider.substitutionCards.firstWhere(
        (c) => c.id == createdCard.id,
      );
      expect(updated.originalName, 'Whipping Cream');
      expect(updated.originalQuantity, '2 cups');
      expect(updated.substitutes, hasLength(1));
      expect(updated.substitutes.first.name, 'Chilled Coconut Cream');
      expect(updated.isFavorite, isTrue);
      expect(updated.rating, 5);
      expect(updated.createdAt, createdCard.createdAt);
      expect(
        provider.cookingNotes.first.experience,
        'Updated pancake experience.',
      );

      // --- DELETE ---
      await provider.deleteSubstitutionCard(secondCard.id);
      await provider.deleteCookingNote(note.id);
      await provider.removeOriginalIngredient(missing.id);
      await provider.removeCustomSubstitution(customItem.compositeKey);

      await db.close();

      // --- SESSION 4: VERIFY DELETE after reopen ---
      db = await openDiskDb(dbPath);
      provider = SavedProvider(storage, database: db);
      await provider.loadFromDatabase();

      expect(provider.substitutionCards, hasLength(1));
      expect(provider.substitutionCards.first.id, createdCard.id);
      expect(provider.cookingNotes, isEmpty);
      expect(provider.originalIngredients, isEmpty);
      expect(provider.customSubstitutions, isEmpty);

      await db.close();
    },
  );
}
