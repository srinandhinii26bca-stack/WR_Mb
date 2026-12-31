abstract final class AppConstants {
  static const String appName = 'Recipe Ingredient Substitution';
  static const String appShortName = 'SubChef';

  // Local asset paths
  static const String substitutionsAssetPath = 'assets/data/substitutions.json';

  // SharedPreferences storage keys
  static const String keyThemeMode = 'app_theme_mode';
  static const String keyDefaultDietaryTags = 'default_dietary_tags';
  static const String keyFavoriteIngredientIds = 'favorite_ingredient_ids';
  static const String keyFavoriteSubstitutionKeys =
      'favorite_substitution_keys';
  static const String keyCustomSubstitutions = 'custom_substitutions';
  static const String keyOriginalIngredients = 'original_ingredients';
  static const String keyCookingNotes = 'cooking_notes';
  static const String keySubstitutionCards = 'substitution_cards';
  static const String keySubstitutionHistory = 'substitution_history';

  // Limits
  static const int maxHistoryEntries = 30;
}
