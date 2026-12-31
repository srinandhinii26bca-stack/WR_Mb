import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/cooking_note.dart';
import '../models/dietary_tag.dart';
import '../models/original_ingredient_entry.dart';
import '../models/saved_substitution_item.dart';
import '../models/substitution_card_record.dart';
import '../models/substitution_history_entry.dart';

class LocalStorageService {
  LocalStorageService(this._prefs);

  final SharedPreferences _prefs;

  ThemeMode loadThemeMode() {
    final value = _prefs.getString(AppConstants.keyThemeMode);
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> saveThemeMode(ThemeMode mode) {
    return _prefs.setString(AppConstants.keyThemeMode, mode.name);
  }

  Set<DietaryTag> loadDefaultDietaryTags() {
    final values =
        _prefs.getStringList(AppConstants.keyDefaultDietaryTags) ?? const [];
    return values.map(DietaryTag.fromName).whereType<DietaryTag>().toSet();
  }

  Future<void> saveDefaultDietaryTags(Set<DietaryTag> tags) {
    return _prefs.setStringList(
      AppConstants.keyDefaultDietaryTags,
      tags.map((tag) => tag.name).toList(),
    );
  }

  Set<String> loadFavoriteIds() {
    final values =
        _prefs.getStringList(AppConstants.keyFavoriteIngredientIds) ?? const [];
    return values.toSet();
  }

  Future<void> saveFavoriteIds(Set<String> ids) {
    return _prefs.setStringList(
      AppConstants.keyFavoriteIngredientIds,
      ids.toList(),
    );
  }

  Set<String> loadFavoriteSubstitutionKeys() {
    final values =
        _prefs.getStringList(AppConstants.keyFavoriteSubstitutionKeys) ??
        const [];
    return values.toSet();
  }

  Future<void> saveFavoriteSubstitutionKeys(Set<String> keys) {
    return _prefs.setStringList(
      AppConstants.keyFavoriteSubstitutionKeys,
      keys.toList(),
    );
  }

  List<SavedSubstitutionItem> loadCustomSubstitutions() {
    final rawList =
        _prefs.getStringList(AppConstants.keyCustomSubstitutions) ?? const [];
    return rawList
        .map((item) => jsonDecode(item) as Map<String, dynamic>)
        .map(SavedSubstitutionItem.fromJson)
        .toList();
  }

  Future<void> saveCustomSubstitutions(List<SavedSubstitutionItem> items) {
    final encoded = items.map((item) => jsonEncode(item.toJson())).toList();
    return _prefs.setStringList(AppConstants.keyCustomSubstitutions, encoded);
  }

  List<OriginalIngredientEntry> loadOriginalIngredients() {
    final rawList =
        _prefs.getStringList(AppConstants.keyOriginalIngredients) ?? const [];
    return rawList
        .map((item) => jsonDecode(item) as Map<String, dynamic>)
        .map(OriginalIngredientEntry.fromJson)
        .toList();
  }

  Future<void> saveOriginalIngredients(List<OriginalIngredientEntry> items) {
    final encoded = items.map((item) => jsonEncode(item.toJson())).toList();
    return _prefs.setStringList(AppConstants.keyOriginalIngredients, encoded);
  }

  List<CookingNote> loadCookingNotes() {
    final rawList = _prefs.getStringList(AppConstants.keyCookingNotes) ?? const [];
    return rawList
        .map((item) => jsonDecode(item) as Map<String, dynamic>)
        .map(CookingNote.fromJson)
        .toList();
  }

  Future<void> saveCookingNotes(List<CookingNote> notes) {
    final encoded = notes.map((note) => jsonEncode(note.toJson())).toList();
    return _prefs.setStringList(AppConstants.keyCookingNotes, encoded);
  }

  List<SubstitutionCardRecord> loadSubstitutionCards() {
    final rawList =
        _prefs.getStringList(AppConstants.keySubstitutionCards) ?? const [];
    return rawList
        .map((item) => jsonDecode(item) as Map<String, dynamic>)
        .map(SubstitutionCardRecord.fromJson)
        .toList();
  }

  Future<void> saveSubstitutionCards(List<SubstitutionCardRecord> cards) {
    final encoded = cards.map((card) => jsonEncode(card.toJson())).toList();
    return _prefs.setStringList(AppConstants.keySubstitutionCards, encoded);
  }

  List<SubstitutionHistoryEntry> loadHistory() {
    final rawList =
        _prefs.getStringList(AppConstants.keySubstitutionHistory) ?? const [];
    return rawList
        .map((item) => jsonDecode(item) as Map<String, dynamic>)
        .map(SubstitutionHistoryEntry.fromJson)
        .toList();
  }

  Future<void> saveHistory(List<SubstitutionHistoryEntry> entries) {
    final encoded = entries
        .take(AppConstants.maxHistoryEntries)
        .map((entry) => jsonEncode(entry.toJson()))
        .toList();
    return _prefs.setStringList(AppConstants.keySubstitutionHistory, encoded);
  }
}
