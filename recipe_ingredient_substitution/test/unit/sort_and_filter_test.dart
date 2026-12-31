import 'package:flutter_test/flutter_test.dart';
import 'package:recipe_ingredient_substitution/core/constants/app_categories.dart';
import 'package:recipe_ingredient_substitution/models/substitution_card_record.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/services/database_helper.dart';
import 'package:recipe_ingredient_substitution/services/database_schema.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test(
    'Sorts and filters substitution cards by A-Z, recently added, favourites, category, and most used',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: DatabaseSchema.databaseVersion,
          onConfigure: (db) async {
            await db.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: DatabaseHelper.createSchema,
        ),
      );
      final helper = DatabaseHelper.forTesting(db);
      final provider = SavedProvider(storage, database: helper);
      await provider.loadFromDatabase();

      final c1 = await provider.saveSubstitutionCard(
        originalName: 'Sugar',
        category: AppCategories.sweeteners,
        substitutes: const [SubstituteOption(name: 'Honey')],
        isFavorite: false,
        usageCount: 1,
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final c2 = await provider.saveSubstitutionCard(
        originalName: 'Buttermilk',
        category: AppCategories.dairyProducts,
        substitutes: const [SubstituteOption(name: 'Milk + Lemon')],
        isFavorite: true,
        usageCount: 5,
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final c3 = await provider.saveSubstitutionCard(
        originalName: 'Applesauce',
        category: AppCategories.vegetablesAndFruits,
        substitutes: const [SubstituteOption(name: 'Mashed Banana')],
        isFavorite: false,
        usageCount: 2,
      );

      // Alphabetical order
      final alpha = provider.searchSubstitutionCards(
        '',
        sortBy: CardSortOption.alphabetical,
      );
      expect(
        alpha.map((c) => c.originalName).toList(),
        equals(['Applesauce', 'Buttermilk', 'Sugar']),
      );

      // Recently added (newest first)
      final recent = provider.searchSubstitutionCards(
        '',
        sortBy: CardSortOption.recentlyAdded,
      );
      expect(
        recent.map((c) => c.originalName).toList(),
        equals(['Applesauce', 'Buttermilk', 'Sugar']),
      );

      // Favourites first + favourites only filter
      final favFirst = provider.searchSubstitutionCards(
        '',
        sortBy: CardSortOption.favoritesFirst,
      );
      expect(favFirst.first.originalName, 'Buttermilk');

      final favOnly = provider.searchSubstitutionCards('', favouritesOnly: true);
      expect(favOnly.map((c) => c.id).toList(), equals([c2.id]));

      // Ingredient category filter
      final sweeteners = provider.searchSubstitutionCards(
        '',
        categoryFilter: AppCategories.sweeteners,
      );
      expect(sweeteners.map((c) => c.id).toList(), equals([c1.id]));

      // Most frequently used + live usage increment persisted to SQLite
      await provider.recordCardUsage(c3.id);
      await provider.recordCardUsage(c3.id);
      await provider.recordCardUsage(c3.id);
      await provider.recordCardUsage(c3.id); // Applesauce: 2 + 4 = 6

      final reloaded = SavedProvider(storage, database: helper);
      await reloaded.loadFromDatabase();
      final mostUsed = reloaded.searchSubstitutionCards(
        '',
        sortBy: CardSortOption.mostUsed,
      );
      expect(
        mostUsed.map((c) => c.originalName).toList(),
        equals(['Applesauce', 'Buttermilk', 'Sugar']),
      );
      expect(mostUsed.first.usageCount, 6);

      await helper.close();
    },
  );
}
