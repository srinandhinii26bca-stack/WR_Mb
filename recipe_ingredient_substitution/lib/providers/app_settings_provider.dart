import 'package:material_ui/material_ui.dart';

import '../models/dietary_tag.dart';
import '../services/local_storage_service.dart';

class AppSettingsProvider extends ChangeNotifier {
  AppSettingsProvider(this._storage)
    : _themeMode = _storage.loadThemeMode(),
      _defaultDietaryTags = _storage.loadDefaultDietaryTags();

  final LocalStorageService _storage;
  ThemeMode _themeMode;
  Set<DietaryTag> _defaultDietaryTags;

  ThemeMode get themeMode => _themeMode;
  Set<DietaryTag> get defaultDietaryTags =>
      Set.unmodifiable(_defaultDietaryTags);

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _storage.saveThemeMode(mode);
  }

  Future<void> toggleDefaultDietaryTag(DietaryTag tag) async {
    final updated = Set<DietaryTag>.from(_defaultDietaryTags);
    if (!updated.remove(tag)) {
      updated.add(tag);
    }
    _defaultDietaryTags = updated;
    notifyListeners();
    await _storage.saveDefaultDietaryTags(updated);
  }
}
