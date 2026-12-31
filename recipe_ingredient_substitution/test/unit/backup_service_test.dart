import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:recipe_ingredient_substitution/core/constants/app_categories.dart';
import 'package:recipe_ingredient_substitution/models/dietary_tag.dart';
import 'package:recipe_ingredient_substitution/models/substitution_card_record.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/services/backup_service.dart';
import 'package:recipe_ingredient_substitution/services/database_helper.dart';
import 'package:recipe_ingredient_substitution/services/database_schema.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  const service = BackupService();

  test('exports and parses CSV with proper RFC 4180 escaping', () {
    final card = SubstitutionCardRecord(
      id: 'card_csv_1',
      originalName: 'Buttermilk, cultured',
      category: AppCategories.dairyProducts,
      originalQuantity: '1 cup',
      substitutes: const [
        SubstituteOption(
          name: 'Milk + "Fresh" Lemon',
          quantity: '1 cup + 1 tbsp',
        ),
        SubstituteOption(name: 'Plain Yogurt', quantity: '3/4 cup'),
      ],
      experience: 'Great in\npancakes',
      rating: 5,
      dietaryTags: const [DietaryTag.vegetarian, DietaryTag.glutenFree],
      isFavorite: true,
      usageCount: 3,
      createdAt: DateTime(2026, 12, 31, 10, 0),
      updatedAt: DateTime(2026, 12, 31, 11, 0),
    );

    final csv = service.exportToCsv(substitutionCards: [card]);
    expect(csv, contains('Original Ingredient,Category,Original Quantity'));
    expect(csv, contains('"Buttermilk, cultured"'));
    expect(csv, contains('"Milk + ""Fresh"" Lemon"'));
    expect(csv, contains('"Great in\npancakes"'));
    expect(csv, contains('Plain Yogurt'));
    expect(csv, contains('Yes,3'));
  });

  test('saves, lists, loads JSON backup file and rejects malformed JSON', () async {
    final tempDir = await Directory.systemTemp.createTemp('backup_test_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final card = SubstitutionCardRecord(
      id: 'card_json_1',
      originalName: 'Egg',
      category: AppCategories.bakingIngredients,
      originalQuantity: '1 large',
      substitutes: const [SubstituteOption(name: 'Flax Egg', quantity: '1 tbsp')],
      experience: 'Fluffy muffins',
      isFavorite: true,
      usageCount: 4,
      createdAt: DateTime(2026, 12, 30),
      updatedAt: DateTime(2026, 12, 31),
    );

    final json = service.exportToJson(
      substitutionCards: [card],
      originalIngredients: const [],
      cookingNotes: const [],
      customSubstitutions: const [],
      favoriteIngredientIds: {'butter'},
      favoriteSubstitutionKeys: {'egg::sub_flax'},
    );

    final file = await service.saveExportFile(
      content: json,
      extension: 'json',
      baseDirectory: tempDir,
      timestamp: DateTime(2026, 12, 31, 15, 35, 0),
    );
    expect(file.path.endsWith('recipe_substitutions_2026-12-31_153500.json'), isTrue);

    final files = await service.listBackupFiles(baseDirectory: tempDir);
    expect(files, hasLength(1));

    final payload = await service.loadBackupFromFile(files.first.file);
    expect(payload.substitutionCards, hasLength(1));
    expect(payload.substitutionCards.first.originalName, 'Egg');
    expect(payload.substitutionCards.first.usageCount, 4);
    expect(payload.favoriteIngredientIds, contains('butter'));
    expect(payload.favoriteSubstitutionKeys, contains('egg::sub_flax'));

    expect(
      () => service.parseBackupJson('{not valid json'),
      throwsA(isA<BackupFormatException>()),
    );
    expect(
      () => service.parseBackupJson('{"hello": "world"}'),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('SavedProvider restores backups into SQLite in Merge and Replace modes', () async {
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

    // Existing card
    await provider.saveSubstitutionCard(
      existingId: 'existing_1',
      originalName: 'Butter',
      category: AppCategories.oilsAndFats,
      substitutes: const [SubstituteOption(name: 'Olive Oil')],
    );

    final backupJson = service.exportToJson(
      substitutionCards: [
        SubstitutionCardRecord(
          id: 'backup_1',
          originalName: 'Sour Cream',
          category: AppCategories.dairyProducts,
          substitutes: const [SubstituteOption(name: 'Greek Yogurt')],
          isFavorite: true,
          createdAt: DateTime(2026, 12, 31),
          updatedAt: DateTime(2026, 12, 31),
        ),
      ],
      originalIngredients: const [],
      cookingNotes: const [],
      customSubstitutions: const [],
      favoriteIngredientIds: const {},
      favoriteSubstitutionKeys: const {},
    );
    final payload = service.parseBackupJson(backupJson);

    // Merge keeps existing Butter and adds Sour Cream
    await provider.restoreFromBackup(payload, replaceExisting: false);
    expect(provider.substitutionCards, hasLength(2));

    // Replace clears Butter and keeps only Sour Cream
    await provider.restoreFromBackup(payload, replaceExisting: true);
    expect(provider.substitutionCards, hasLength(1));
    expect(provider.substitutionCards.first.originalName, 'Sour Cream');
    expect(provider.substitutionCards.first.isFavorite, isTrue);

    await helper.close();
  });
}
