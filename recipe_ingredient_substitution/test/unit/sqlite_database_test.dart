import 'package:flutter_test/flutter_test.dart';
import 'package:recipe_ingredient_substitution/models/cooking_note.dart';
import 'package:recipe_ingredient_substitution/models/dietary_tag.dart';
import 'package:recipe_ingredient_substitution/models/original_ingredient_entry.dart';
import 'package:recipe_ingredient_substitution/models/substitution_card_record.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/services/database_helper.dart';
import 'package:recipe_ingredient_substitution/services/database_schema.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  Future<Database> openInMemoryDb() async {
    return databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: DatabaseSchema.databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: DatabaseHelper.createSchema,
      ),
    );
  }

  test(
    'SQLite creates normalized tables, seeds categories, and cascades deletes',
    () async {
      final db = await openInMemoryDb();
      final helper = DatabaseHelper.forTesting(db);

      final categories = await helper.fetchCategories();
      expect(
        categories,
        containsAll([
          'Dairy Products',
          'Oils & Fats',
          'Baking Ingredients',
          'Sweeteners',
          'Spices & Seasonings',
          'Vegetables & Fruits',
          'Grains & Flours',
          'Other Ingredients',
        ]),
      );

      final card = SubstitutionCardRecord(
        id: 'card_sql_1',
        originalName: 'Buttermilk',
        category: 'Dairy',
        originalQuantity: '1 cup',
        substitutes: const [
          SubstituteOption(
            name: 'Milk + Lemon Juice',
            quantity: '1 cup milk + 1 tbsp lemon',
          ),
          SubstituteOption(name: 'Plain Yogurt'),
        ],
        experience: 'Great in pancakes.',
        preparationInstructions: 'Rest 5 minutes.',
        tasteDifference: 'Mild tang.',
        textureChanges: 'Fluffy crumb.',
        otherObservations: 'Use whole milk if possible.',
        rating: 5,
        dietaryTags: const [DietaryTag.vegetarian, DietaryTag.glutenFree],
        isFavorite: true,
        createdAt: DateTime(2026, 12, 31, 10, 0),
        updatedAt: DateTime(2026, 12, 31, 10, 30),
      );

      await helper.upsertSubstitutionCard(card);
      final fetched = await helper.fetchSubstitutionCards();
      expect(fetched, hasLength(1));
      expect(fetched.first.originalName, 'Buttermilk');
      expect(fetched.first.originalQuantity, '1 cup');
      expect(fetched.first.substitutes, hasLength(2));
      expect(fetched.first.substitutes.last.quantity, isNull);
      expect(fetched.first.tasteDifference, 'Mild tang.');
      expect(fetched.first.rating, 5);
      expect(fetched.first.isFavorite, isTrue);
      expect(
        fetched.first.dietaryTags,
        containsAll([DietaryTag.vegetarian, DietaryTag.glutenFree]),
      );

      // Toggle favorite status
      await helper.setCardFavorite('card_sql_1', false);
      expect((await helper.fetchSubstitutionCards()).first.isFavorite, isFalse);

      // Deleting card cascades to original_ingredients, substitute_ingredients, cooking_notes
      await helper.deleteSubstitutionCard('card_sql_1');
      expect(await helper.fetchSubstitutionCards(), isEmpty);
      final subRows = await db.query(DatabaseSchema.tableSubstituteIngredients);
      final origRows = await db.query(DatabaseSchema.tableOriginalIngredients);
      final noteRows = await db.query(DatabaseSchema.tableCookingNotes);
      expect(subRows, isEmpty);
      expect(origRows, isEmpty);
      expect(noteRows, isEmpty);

      await helper.close();
    },
  );

  test(
    'SavedProvider persists original ingredients, notes, and cards via SQLite and migrates legacy prefs',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      // Seed legacy SharedPreferences before opening SQLite
      await storage.saveOriginalIngredients([
        OriginalIngredientEntry(
          id: 'orig_legacy',
          name: 'Brown Sugar',
          category: 'Sweeteners',
          quantity: '1/2 cup',
          addedAt: DateTime(2026, 12, 30),
        ),
      ]);
      await storage.saveCookingNotes([
        CookingNote(
          id: 'note_legacy',
          ingredientId: 'buttermilk',
          ingredientName: 'Buttermilk',
          tasteDifference: 'Legacy migrated note',
          updatedAt: DateTime(2026, 12, 30),
        ),
      ]);

      final db = await openInMemoryDb();
      final helper = DatabaseHelper.forTesting(db);
      final provider = SavedProvider(storage, database: helper);
      await provider.loadFromDatabase();

      expect(provider.isUsingSqlite, isTrue);
      expect(provider.originalIngredients, hasLength(1));
      expect(provider.originalIngredients.first.name, 'Brown Sugar');
      expect(provider.cookingNotes, hasLength(1));
      expect(
        provider.cookingNotes.first.tasteDifference,
        'Legacy migrated note',
      );

      // Save new card directly to SQLite and verify fresh load reads it back
      await provider.saveSubstitutionCard(
        originalName: 'Egg',
        category: 'Baking',
        originalQuantity: '1 large',
        substitutes: const [
          SubstituteOption(name: 'Flax Egg', quantity: '1 tbsp + 3 tbsp water'),
        ],
        experience: 'Worked well in muffins.',
        isFavorite: true,
      );

      final reloaded = SavedProvider(storage, database: helper);
      await reloaded.loadFromDatabase();
      expect(reloaded.substitutionCards, hasLength(1));
      expect(reloaded.substitutionCards.first.originalName, 'Egg');
      expect(reloaded.substitutionCards.first.isFavorite, isTrue);

      await helper.close();
    },
  );
}
