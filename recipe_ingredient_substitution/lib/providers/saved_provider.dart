import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../models/dietary_tag.dart';
import '../models/original_ingredient_entry.dart';
import '../models/saved_substitution_item.dart';
import '../models/substitution.dart';
import '../models/substitution_history_entry.dart';
import '../services/local_storage_service.dart';

class SavedProvider extends ChangeNotifier {
  SavedProvider(this._storage)
    : _favoriteIds = _storage.loadFavoriteIds(),
      _favoriteSubstitutionKeys = _storage.loadFavoriteSubstitutionKeys(),
      _customSubstitutions = _storage.loadCustomSubstitutions(),
      _originalIngredients = _storage.loadOriginalIngredients(),
      _history = _storage.loadHistory();

  final LocalStorageService _storage;
  final Uuid _uuid = const Uuid();
  Set<String> _favoriteIds;
  Set<String> _favoriteSubstitutionKeys;
  List<SavedSubstitutionItem> _customSubstitutions;
  List<OriginalIngredientEntry> _originalIngredients;
  List<SubstitutionHistoryEntry> _history;

  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  Set<String> get favoriteSubstitutionKeys =>
      Set.unmodifiable(_favoriteSubstitutionKeys);
  List<SavedSubstitutionItem> get customSubstitutions =>
      List.unmodifiable(_customSubstitutions);
  List<OriginalIngredientEntry> get originalIngredients =>
      List.unmodifiable(_originalIngredients);
  List<SubstitutionHistoryEntry> get history => List.unmodifiable(_history);

  /// Total unique count of saved substitutions (favorited + user-added custom swaps).
  int get totalSavedSubstitutionCount {
    final uniqueKeys = <String>{
      ..._favoriteSubstitutionKeys,
      for (final item in _customSubstitutions) item.compositeKey,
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
    if (!updated.remove(ingredientId)) {
      updated.add(ingredientId);
    }
    _favoriteIds = updated;
    notifyListeners();
    await _storage.saveFavoriteIds(updated);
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
    await _storage.saveFavoriteSubstitutionKeys(updated);
    return added;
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
    final now = DateTime.now();
    final normalizedIngredientId = ingredientName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');

    final substitution = Substitution(
      id: 'custom_${_uuid.v4()}',
      name: substituteName.trim(),
      ratio: ratio.trim(),
      bestFor: bestFor.trim().isEmpty ? 'General cooking' : bestFor.trim(),
      notes: notes.trim(),
      dietaryTags: dietaryTags,
      confidence: confidence,
      isCustom: true,
      addedAt: now,
    );

    final item = SavedSubstitutionItem(
      ingredientId: normalizedIngredientId.isEmpty
          ? 'custom_${_uuid.v4()}'
          : normalizedIngredientId,
      ingredientName: ingredientName.trim(),
      category: category.trim(),
      defaultUnit: defaultUnit.trim().isEmpty ? '1 cup' : defaultUnit.trim(),
      substitution: substitution,
      savedAt: now,
    );

    _customSubstitutions = [item, ..._customSubstitutions];
    notifyListeners();
    await _storage.saveCustomSubstitutions(_customSubstitutions);
    return item;
  }

  Future<void> removeCustomSubstitution(String compositeKey) async {
    _customSubstitutions = _customSubstitutions
        .where((item) => item.compositeKey != compositeKey)
        .toList();
    if (_favoriteSubstitutionKeys.remove(compositeKey)) {
      await _storage.saveFavoriteSubstitutionKeys(_favoriteSubstitutionKeys);
    }
    notifyListeners();
    await _storage.saveCustomSubstitutions(_customSubstitutions);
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
    await _storage.saveOriginalIngredients(_originalIngredients);
    return entry;
  }

  Future<void> removeOriginalIngredient(String id) async {
    _originalIngredients = _originalIngredients
        .where((item) => item.id != id)
        .toList();
    notifyListeners();
    await _storage.saveOriginalIngredients(_originalIngredients);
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
}
