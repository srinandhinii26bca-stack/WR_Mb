import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_categories.dart';
import '../core/constants/app_constants.dart';
import '../models/cooking_note.dart';
import '../models/dietary_tag.dart';
import '../models/original_ingredient_entry.dart';
import '../models/reverse_substitute_match.dart';
import '../models/saved_substitution_item.dart';
import '../models/substitution.dart';
import '../models/substitution_card_record.dart';
import '../models/substitution_history_entry.dart';
import '../services/backup_service.dart';
import '../services/database_helper.dart';
import '../services/local_storage_service.dart';

class SavedProvider extends ChangeNotifier {
  SavedProvider(this._storage, {this._database})
    : _favoriteIds = _database == null ? _storage.loadFavoriteIds() : {},
      _favoriteSubstitutionKeys = _database == null
          ? _storage.loadFavoriteSubstitutionKeys()
          : {},
      _customSubstitutions = _database == null
          ? _storage.loadCustomSubstitutions()
          : const [],
      _originalIngredients = _database == null
          ? _storage.loadOriginalIngredients()
          : const [],
      _cookingNotes = _database == null ? _storage.loadCookingNotes() : const [],
      _substitutionCards = _database == null
          ? _storage.loadSubstitutionCards()
          : const [],
      _history = _storage.loadHistory();

  final LocalStorageService _storage;
  final DatabaseHelper? _database;
  final Uuid _uuid = const Uuid();
  bool _isDatabaseLoaded = false;

  Set<String> _favoriteIds;
  Set<String> _favoriteSubstitutionKeys;
  List<SavedSubstitutionItem> _customSubstitutions;
  List<OriginalIngredientEntry> _originalIngredients;
  List<CookingNote> _cookingNotes;
  List<SubstitutionCardRecord> _substitutionCards;
  List<SubstitutionHistoryEntry> _history;

  bool get isUsingSqlite => _database != null;
  bool get isDatabaseLoaded => _isDatabaseLoaded;

  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  Set<String> get favoriteSubstitutionKeys =>
      Set.unmodifiable(_favoriteSubstitutionKeys);
  List<SavedSubstitutionItem> get customSubstitutions =>
      List.unmodifiable(_customSubstitutions);
  List<OriginalIngredientEntry> get originalIngredients =>
      List.unmodifiable(_originalIngredients);
  List<CookingNote> get cookingNotes => List.unmodifiable(_cookingNotes);
  List<SubstitutionCardRecord> get substitutionCards =>
      List.unmodifiable(_substitutionCards);
  List<SubstitutionHistoryEntry> get history => List.unmodifiable(_history);

  /// Loads structured data from SQLite, migrating any legacy SharedPreferences
  /// records on first launch so existing data is preserved.
  Future<void> loadFromDatabase() async {
    final db = _database;
    if (db == null) return;

    await _migrateLegacyPrefsIfNeeded(db);

    final results = await Future.wait<Object>([
      db.fetchSubstitutionCards(),
      db.fetchOriginalIngredients(),
      db.fetchCookingNotes(),
      db.fetchCustomSubstitutions(),
      db.fetchFavoriteKeysByType('ingredient'),
      db.fetchFavoriteKeysByType('substitution'),
    ]);

    _substitutionCards = results[0] as List<SubstitutionCardRecord>;
    _originalIngredients = results[1] as List<OriginalIngredientEntry>;
    _cookingNotes = results[2] as List<CookingNote>;
    _customSubstitutions = results[3] as List<SavedSubstitutionItem>;
    _favoriteIds = results[4] as Set<String>;
    _favoriteSubstitutionKeys = results[5] as Set<String>;
    _isDatabaseLoaded = true;
    notifyListeners();
  }

  Future<void> _migrateLegacyPrefsIfNeeded(DatabaseHelper db) async {
    final existingCount = await db.countTotalRecords();
    if (existingCount > 0) return;

    final legacyCards = _storage.loadSubstitutionCards();
    for (final card in legacyCards) {
      await db.upsertSubstitutionCard(card);
    }
    final legacyOriginals = _storage.loadOriginalIngredients();
    for (final entry in legacyOriginals) {
      await db.insertOriginalIngredient(entry);
    }
    final legacyNotes = _storage.loadCookingNotes();
    for (final note in legacyNotes) {
      await db.upsertCookingNote(note);
    }
    final legacyCustom = _storage.loadCustomSubstitutions();
    final legacyFavSubKeys = _storage.loadFavoriteSubstitutionKeys();
    for (final item in legacyCustom) {
      await db.upsertCustomSubstitution(
        item,
        isFavorite: legacyFavSubKeys.contains(item.compositeKey),
      );
    }
    for (final id in _storage.loadFavoriteIds()) {
      await db.setFavoriteItem(
        itemKey: id,
        itemType: 'ingredient',
        isFavorite: true,
      );
    }
    for (final key in legacyFavSubKeys) {
      await db.setFavoriteItem(
        itemKey: key,
        itemType: 'substitution',
        isFavorite: true,
      );
    }
  }

  /// Total unique count of saved substitutions (favorited + custom swaps + saved cards).
  int get totalSavedSubstitutionCount {
    final uniqueKeys = <String>{
      ..._favoriteSubstitutionKeys,
      for (final item in _customSubstitutions) item.compositeKey,
      for (final card in _substitutionCards) card.id,
    };
    return uniqueKeys.length;
  }

  /// Key identifying a specific substitution under an ingredient.
  static String substitutionKey(String ingredientId, String substitutionId) =>
      '$ingredientId::$substitutionId';

  bool isFavorite(String ingredientId) => _favoriteIds.contains(ingredientId);

  bool isSubstitutionFavorite(String ingredientId, String substitutionId) =>
      _favoriteSubstitutionKeys.contains(
        substitutionKey(ingredientId, substitutionId),
      );

  Future<void> toggleFavorite(String ingredientId) async {
    final updated = Set<String>.from(_favoriteIds);
    final added = updated.add(ingredientId);
    if (!added) {
      updated.remove(ingredientId);
    }
    _favoriteIds = updated;
    notifyListeners();

    final db = _database;
    if (db != null) {
      await db.setFavoriteItem(
        itemKey: ingredientId,
        itemType: 'ingredient',
        isFavorite: added,
      );
    } else {
      await _storage.saveFavoriteIds(updated);
    }
  }

  Future<bool> toggleFavoriteSubstitution({
    required String ingredientId,
    required String substitutionId,
  }) async {
    final key = substitutionKey(ingredientId, substitutionId);
    final updated = Set<String>.from(_favoriteSubstitutionKeys);
    final added = updated.add(key);
    if (!added) {
      updated.remove(key);
    }
    _favoriteSubstitutionKeys = updated;
    notifyListeners();

    final db = _database;
    if (db != null) {
      await db.setFavoriteItem(
        itemKey: key,
        itemType: 'substitution',
        isFavorite: added,
      );
    } else {
      await _storage.saveFavoriteSubstitutionKeys(updated);
    }
    return added;
  }

  Future<List<SavedSubstitutionItem>> addMultipleCustomSubstitutions({
    required String ingredientName,
    required String category,
    required String defaultUnit,
    required List<({String name, String? quantity})> substitutes,
    required String bestFor,
    required String notes,
    required List<DietaryTag> dietaryTags,
    required String confidence,
    bool markAsFavorite = false,
  }) async {
    final now = DateTime.now();
    final trimmedIngredient = ingredientName.trim();
    final trimmedCategory = category.trim();
    final trimmedUnit = defaultUnit.trim().isEmpty
        ? '1 cup'
        : defaultUnit.trim();
    final trimmedBestFor = bestFor.trim().isEmpty
        ? 'General cooking'
        : bestFor.trim();
    final trimmedNotes = notes.trim();
    final normalizedIngredientId = trimmedIngredient
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final ingredientId = normalizedIngredientId.isEmpty
        ? 'custom_${_uuid.v4()}'
        : normalizedIngredientId;

    final createdItems = <SavedSubstitutionItem>[];
    for (final entry in substitutes) {
      final subName = entry.name.trim();
      if (subName.isEmpty) continue;
      final rawQty = entry.quantity?.trim();
      final ratioText = (rawQty != null && rawQty.isNotEmpty)
          ? rawQty
          : 'As needed';

      final substitution = Substitution(
        id: 'custom_${_uuid.v4()}',
        name: subName,
        ratio: ratioText,
        bestFor: trimmedBestFor,
        notes: trimmedNotes,
        dietaryTags: dietaryTags,
        confidence: confidence,
        isCustom: true,
        addedAt: now,
      );

      createdItems.add(
        SavedSubstitutionItem(
          ingredientId: ingredientId,
          ingredientName: trimmedIngredient,
          category: trimmedCategory,
          defaultUnit: trimmedUnit,
          substitution: substitution,
          savedAt: now,
        ),
      );
    }

    if (createdItems.isEmpty) return const [];

    _customSubstitutions = [...createdItems.reversed, ..._customSubstitutions];
    if (markAsFavorite) {
      _favoriteSubstitutionKeys = {
        ..._favoriteSubstitutionKeys,
        for (final item in createdItems) item.compositeKey,
      };
    }
    notifyListeners();

    final db = _database;
    if (db != null) {
      for (final item in createdItems) {
        await db.upsertCustomSubstitution(item, isFavorite: markAsFavorite);
        if (markAsFavorite) {
          await db.setFavoriteItem(
            itemKey: item.compositeKey,
            itemType: 'substitution',
            isFavorite: true,
          );
        }
      }
    } else {
      if (markAsFavorite) {
        await _storage.saveFavoriteSubstitutionKeys(_favoriteSubstitutionKeys);
      }
      await _storage.saveCustomSubstitutions(_customSubstitutions);
    }
    return createdItems;
  }

  Future<SavedSubstitutionItem> addCustomSubstitution({
    required String ingredientName,
    required String category,
    required String defaultUnit,
    required String substituteName,
    required String ratio,
    required String bestFor,
    required String notes,
    required List<DietaryTag> dietaryTags,
    required String confidence,
  }) async {
    final created = await addMultipleCustomSubstitutions(
      ingredientName: ingredientName,
      category: category,
      defaultUnit: defaultUnit,
      substitutes: [(name: substituteName, quantity: ratio)],
      bestFor: bestFor,
      notes: notes,
      dietaryTags: dietaryTags,
      confidence: confidence,
    );
    return created.first;
  }

  Future<void> removeCustomSubstitution(String compositeKey) async {
    final parts = compositeKey.split('::');
    _customSubstitutions = _customSubstitutions
        .where((item) => item.compositeKey != compositeKey)
        .toList();
    final removedFavorite = _favoriteSubstitutionKeys.remove(compositeKey);
    notifyListeners();

    final db = _database;
    if (db != null) {
      if (parts.length == 2) {
        await db.deleteCustomSubstitution(parts[1]);
      }
      if (removedFavorite) {
        await db.setFavoriteItem(
          itemKey: compositeKey,
          itemType: 'substitution',
          isFavorite: false,
        );
      }
    } else {
      if (removedFavorite) {
        await _storage.saveFavoriteSubstitutionKeys(_favoriteSubstitutionKeys);
      }
      await _storage.saveCustomSubstitutions(_customSubstitutions);
    }
  }

  Future<OriginalIngredientEntry> addOriginalIngredient({
    required String name,
    required String category,
    String? quantity,
  }) async {
    final trimmedName = name.trim();
    final trimmedQuantity = quantity?.trim();
    final entry = OriginalIngredientEntry(
      id: 'orig_${_uuid.v4()}',
      name: trimmedName,
      category: category.trim(),
      quantity: (trimmedQuantity != null && trimmedQuantity.isNotEmpty)
          ? trimmedQuantity
          : null,
      addedAt: DateTime.now(),
    );

    _originalIngredients = [entry, ..._originalIngredients];
    notifyListeners();

    final db = _database;
    if (db != null) {
      await db.insertOriginalIngredient(entry);
    } else {
      await _storage.saveOriginalIngredients(_originalIngredients);
    }
    return entry;
  }

  Future<void> removeOriginalIngredient(String id) async {
    _originalIngredients = _originalIngredients
        .where((item) => item.id != id)
        .toList();
    notifyListeners();

    final db = _database;
    if (db != null) {
      await db.deleteOriginalIngredient(id);
    } else {
      await _storage.saveOriginalIngredients(_originalIngredients);
    }
  }

  List<CookingNote> notesForIngredient(String ingredientId, String name) {
    final normalizedName = name.trim().toLowerCase();
    return _cookingNotes
        .where(
          (note) =>
              note.ingredientId == ingredientId ||
              note.ingredientName.trim().toLowerCase() == normalizedName,
        )
        .toList();
  }

  Future<CookingNote> saveCookingNote({
    String? existingId,
    required String ingredientId,
    required String ingredientName,
    String substitutionName = '',
    String experience = '',
    String preparationInstructions = '',
    String tasteDifference = '',
    String textureChanges = '',
    String otherObservations = '',
    int? rating,
  }) async {
    final trimmedName = ingredientName.trim();
    final resolvedId = ingredientId.trim().isNotEmpty
        ? ingredientId.trim()
        : trimmedName
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
              .replaceAll(RegExp(r'^_+|_+$'), '');

    final note = CookingNote(
      id: existingId ?? 'note_${_uuid.v4()}',
      ingredientId: resolvedId,
      ingredientName: trimmedName,
      substitutionName: substitutionName.trim(),
      experience: experience.trim(),
      preparationInstructions: preparationInstructions.trim(),
      tasteDifference: tasteDifference.trim(),
      textureChanges: textureChanges.trim(),
      otherObservations: otherObservations.trim(),
      rating: rating,
      updatedAt: DateTime.now(),
    );

    _cookingNotes = [
      note,
      ..._cookingNotes.where((item) => item.id != note.id),
    ];
    notifyListeners();

    final db = _database;
    if (db != null) {
      await db.upsertCookingNote(note);
    } else {
      await _storage.saveCookingNotes(_cookingNotes);
    }
    return note;
  }

  Future<void> deleteCookingNote(String id) async {
    _cookingNotes = _cookingNotes.where((item) => item.id != id).toList();
    notifyListeners();

    final db = _database;
    if (db != null) {
      await db.deleteCookingNote(id);
    } else {
      await _storage.saveCookingNotes(_cookingNotes);
    }
  }

  Future<SubstitutionCardRecord> saveSubstitutionCard({
    String? existingId,
    DateTime? existingCreatedAt,
    required String originalName,
    required String category,
    String? originalQuantity,
    required List<SubstituteOption> substitutes,
    String experience = '',
    String preparationInstructions = '',
    String tasteDifference = '',
    String textureChanges = '',
    String otherObservations = '',
    int? rating,
    List<DietaryTag> dietaryTags = const [],
    bool isFavorite = false,
    int? usageCount,
  }) async {
    final now = DateTime.now();
    final trimmedOriginalQty = originalQuantity?.trim();
    int preservedUsage = usageCount ?? 0;
    if (usageCount == null && existingId != null) {
      for (final item in _substitutionCards) {
        if (item.id == existingId) {
          preservedUsage = item.usageCount;
          break;
        }
      }
    }
    final record = SubstitutionCardRecord(
      id: existingId ?? 'card_${_uuid.v4()}',
      originalName: originalName.trim(),
      category: category.trim(),
      originalQuantity:
          (trimmedOriginalQty != null && trimmedOriginalQty.isNotEmpty)
          ? trimmedOriginalQty
          : null,
      substitutes: substitutes
          .where((s) => s.name.trim().isNotEmpty)
          .map(
            (s) => SubstituteOption(
              name: s.name.trim(),
              quantity: (s.quantity != null && s.quantity!.trim().isNotEmpty)
                  ? s.quantity!.trim()
                  : null,
            ),
          )
          .toList(),
      experience: experience.trim(),
      preparationInstructions: preparationInstructions.trim(),
      tasteDifference: tasteDifference.trim(),
      textureChanges: textureChanges.trim(),
      otherObservations: otherObservations.trim(),
      rating: rating,
      dietaryTags: dietaryTags,
      isFavorite: isFavorite,
      usageCount: preservedUsage,
      createdAt: existingCreatedAt ?? now,
      updatedAt: now,
    );

    _substitutionCards = [
      record,
      ..._substitutionCards.where((item) => item.id != record.id),
    ];
    notifyListeners();

    final db = _database;
    if (db != null) {
      await db.upsertSubstitutionCard(record);
    } else {
      await _storage.saveSubstitutionCards(_substitutionCards);
    }
    return record;
  }

  Future<void> toggleCardFavorite(String id) async {
    bool newStatus = false;
    _substitutionCards = _substitutionCards.map((card) {
      if (card.id == id) {
        newStatus = !card.isFavorite;
        return card.copyWith(isFavorite: newStatus);
      }
      return card;
    }).toList();
    notifyListeners();

    final db = _database;
    if (db != null) {
      await db.setCardFavorite(id, newStatus);
    } else {
      await _storage.saveSubstitutionCards(_substitutionCards);
    }
  }

  Future<void> recordCardUsage(String id) async {
    _substitutionCards = _substitutionCards.map((card) {
      if (card.id == id) {
        return card.copyWith(usageCount: card.usageCount + 1);
      }
      return card;
    }).toList();
    notifyListeners();

    final db = _database;
    if (db != null) {
      await db.incrementCardUsage(id);
    } else {
      await _storage.saveSubstitutionCards(_substitutionCards);
    }
  }

  Future<void> deleteSubstitutionCard(String id) async {
    _substitutionCards = _substitutionCards
        .where((card) => card.id != id)
        .toList();
    notifyListeners();

    final db = _database;
    if (db != null) {
      await db.deleteSubstitutionCard(id);
    } else {
      await _storage.saveSubstitutionCards(_substitutionCards);
    }
  }

  /// Searches, filters, and sorts saved substitution cards.
  ///
  /// When [rawQuery] is non-empty, exact/prefix original ingredient matches are
  /// prioritized first; ties and browse views follow [sortBy].
  List<SubstitutionCardRecord> searchSubstitutionCards(
    String rawQuery, {
    Set<DietaryTag> dietaryFilters = const {},
    String? categoryFilter,
    bool favouritesOnly = false,
    CardSortOption sortBy = CardSortOption.recentlyAdded,
  }) {
    final query = rawQuery.trim().toLowerCase();
    final normalizedCategory = categoryFilter != null
        ? AppCategories.normalize(categoryFilter)
        : null;

    final matches = _substitutionCards.where((card) {
      if (favouritesOnly && !card.isFavorite) {
        return false;
      }
      if (normalizedCategory != null &&
          AppCategories.normalize(card.category) != normalizedCategory) {
        return false;
      }
      if (dietaryFilters.isNotEmpty &&
          !dietaryFilters.every(card.dietaryTags.contains)) {
        return false;
      }
      if (query.isEmpty) return true;
      return card.originalName.toLowerCase().contains(query) ||
          card.category.toLowerCase().contains(query) ||
          card.substitutes.any((s) => s.name.toLowerCase().contains(query));
    }).toList();

    int rank(SubstitutionCardRecord card) {
      final original = card.originalName.toLowerCase();
      if (original == query) return 0;
      if (original.startsWith(query)) return 1;
      if (original.contains(query)) return 2;
      if (card.substitutes.any((s) => s.name.toLowerCase().startsWith(query))) {
        return 3;
      }
      return 4;
    }

    int compareBySort(SubstitutionCardRecord a, SubstitutionCardRecord b) {
      return switch (sortBy) {
        CardSortOption.alphabetical => a.originalName.toLowerCase().compareTo(
          b.originalName.toLowerCase(),
        ),
        CardSortOption.recentlyAdded => b.updatedAt.compareTo(a.updatedAt),
        CardSortOption.favoritesFirst => () {
          if (a.isFavorite != b.isFavorite) {
            return a.isFavorite ? -1 : 1;
          }
          return b.updatedAt.compareTo(a.updatedAt);
        }(),
        CardSortOption.mostUsed => () {
          final usageDiff = b.usageCount.compareTo(a.usageCount);
          if (usageDiff != 0) return usageDiff;
          return b.updatedAt.compareTo(a.updatedAt);
        }(),
      };
    }

    matches.sort((a, b) {
      if (query.isNotEmpty) {
        final scoreDiff = rank(a).compareTo(rank(b));
        if (scoreDiff != 0) return scoreDiff;
      }
      return compareBySort(a, b);
    });
    return matches;
  }

  /// Reverse-searches saved substitution cards by substitute ingredient name
  /// to identify which original ingredients that substitute can replace.
  List<ReverseCardMatch> searchCardsBySubstitute(
    String rawQuery, {
    Set<DietaryTag> dietaryFilters = const {},
    String? categoryFilter,
  }) {
    final query = rawQuery.trim().toLowerCase();
    final normalizedCategory = categoryFilter != null
        ? AppCategories.normalize(categoryFilter)
        : null;
    final matches = <ReverseCardMatch>[];

    for (final card in _substitutionCards) {
      if (normalizedCategory != null &&
          AppCategories.normalize(card.category) != normalizedCategory) {
        continue;
      }
      if (dietaryFilters.isNotEmpty &&
          !dietaryFilters.every(card.dietaryTags.contains)) {
        continue;
      }
      for (final sub in card.substitutes) {
        if (query.isEmpty || sub.name.toLowerCase().contains(query)) {
          matches.add(ReverseCardMatch(card: card, substitute: sub));
        }
      }
    }

    if (query.isEmpty) return matches;

    int rank(ReverseCardMatch match) {
      final name = match.substitute.name.toLowerCase();
      if (name == query) return 0;
      if (name.startsWith(query)) return 1;
      return 2;
    }

    matches.sort((a, b) {
      final scoreDiff = rank(a).compareTo(rank(b));
      if (scoreDiff != 0) return scoreDiff;
      return b.card.updatedAt.compareTo(a.card.updatedAt);
    });
    return matches;
  }

  Future<void> recordView({
    required String ingredientId,
    required String ingredientName,
    required String substitutionName,
  }) async {
    final entry = SubstitutionHistoryEntry(
      id: _uuid.v4(),
      ingredientId: ingredientId,
      ingredientName: ingredientName,
      substitutionName: substitutionName,
      viewedAt: DateTime.now(),
    );

    _history = [
      entry,
      ..._history.where(
        (item) =>
            item.ingredientId != ingredientId ||
            item.substitutionName != substitutionName,
      ),
    ].take(AppConstants.maxHistoryEntries).toList();
    notifyListeners();
    await _storage.saveHistory(_history);
  }

  Future<void> clearHistory() async {
    _history = const [];
    notifyListeners();
    await _storage.saveHistory(const []);
  }

  /// Restores user data from a validated [BackupPayload].
  /// When [replaceExisting] is `true`, existing saved records are cleared first.
  Future<void> restoreFromBackup(
    BackupPayload payload, {
    bool replaceExisting = false,
  }) async {
    final db = _database;

    if (replaceExisting) {
      if (db != null) {
        final rawDb = await db.database;
        await rawDb.transaction((txn) async {
          await txn.delete('substitute_ingredients');
          await txn.delete('cooking_notes');
          await txn.delete('original_ingredients');
          await txn.delete('substitution_cards');
          await txn.delete('custom_substitutions');
          await txn.delete('favorite_items');
        });
      }
      _substitutionCards = [];
      _originalIngredients = [];
      _cookingNotes = [];
      _customSubstitutions = [];
      _favoriteIds = {};
      _favoriteSubstitutionKeys = {};
    }

    if (db != null) {
      for (final card in payload.substitutionCards) {
        await db.upsertSubstitutionCard(card);
      }
      for (final entry in payload.originalIngredients) {
        await db.insertOriginalIngredient(entry);
      }
      for (final note in payload.cookingNotes) {
        await db.upsertCookingNote(note);
      }
      for (final item in payload.customSubstitutions) {
        await db.upsertCustomSubstitution(
          item,
          isFavorite: payload.favoriteSubstitutionKeys.contains(
            item.compositeKey,
          ),
        );
      }
      for (final id in payload.favoriteIngredientIds) {
        await db.setFavoriteItem(
          itemKey: id,
          itemType: 'ingredient',
          isFavorite: true,
        );
      }
      for (final key in payload.favoriteSubstitutionKeys) {
        await db.setFavoriteItem(
          itemKey: key,
          itemType: 'substitution',
          isFavorite: true,
        );
      }
      await loadFromDatabase();
      return;
    }

    // SharedPreferences fallback (e.g., widget tests without SQLite injected)
    final cardsById = <String, SubstitutionCardRecord>{
      for (final c in _substitutionCards) c.id: c,
      for (final c in payload.substitutionCards) c.id: c,
    };
    final originalsById = <String, OriginalIngredientEntry>{
      for (final o in _originalIngredients) o.id: o,
      for (final o in payload.originalIngredients) o.id: o,
    };
    final notesById = <String, CookingNote>{
      for (final n in _cookingNotes) n.id: n,
      for (final n in payload.cookingNotes) n.id: n,
    };
    final customByKey = <String, SavedSubstitutionItem>{
      for (final s in _customSubstitutions) s.compositeKey: s,
      for (final s in payload.customSubstitutions) s.compositeKey: s,
    };

    _substitutionCards = cardsById.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _originalIngredients = originalsById.values.toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    _cookingNotes = notesById.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _customSubstitutions = customByKey.values.toList()
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    _favoriteIds = {..._favoriteIds, ...payload.favoriteIngredientIds};
    _favoriteSubstitutionKeys = {
      ..._favoriteSubstitutionKeys,
      ...payload.favoriteSubstitutionKeys,
    };
    notifyListeners();

    await _storage.saveSubstitutionCards(_substitutionCards);
    await _storage.saveOriginalIngredients(_originalIngredients);
    await _storage.saveCookingNotes(_cookingNotes);
    await _storage.saveCustomSubstitutions(_customSubstitutions);
    await _storage.saveFavoriteIds(_favoriteIds);
    await _storage.saveFavoriteSubstitutionKeys(_favoriteSubstitutionKeys);
  }
}
