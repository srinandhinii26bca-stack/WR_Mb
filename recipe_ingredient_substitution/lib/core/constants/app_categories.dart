/// Canonical ingredient categories used across forms, filters, icons, and
/// SQLite seeding.
abstract final class AppCategories {
  static const String dairyProducts = 'Dairy Products';
  static const String oilsAndFats = 'Oils & Fats';
  static const String bakingIngredients = 'Baking Ingredients';
  static const String sweeteners = 'Sweeteners';
  static const String spicesAndSeasonings = 'Spices & Seasonings';
  static const String vegetablesAndFruits = 'Vegetables & Fruits';
  static const String grainsAndFlours = 'Grains & Flours';
  static const String otherIngredients = 'Other Ingredients';

  static const List<String> all = [
    dairyProducts,
    oilsAndFats,
    bakingIngredients,
    sweeteners,
    spicesAndSeasonings,
    vegetablesAndFruits,
    grainsAndFlours,
    otherIngredients,
  ];

  /// Maps legacy or shorthand category labels to their canonical display name.
  static String normalize(String raw) {
    final value = raw.trim().toLowerCase();
    return switch (value) {
      'dairy' || 'dairy products' || 'daily products' => dairyProducts,
      'oils & fats' || 'oils and fats' || 'fats & oils' || 'oils' || 'fats' =>
        oilsAndFats,
      'baking' || 'baking ingredients' => bakingIngredients,
      'sweeteners' || 'sweetener' || 'sweetners' => sweeteners,
      'spices & seasonings' ||
      'spices and seasonings' ||
      'spices & herbs' ||
      'spices' ||
      'herbs' => spicesAndSeasonings,
      'vegetables & fruits' ||
      'vegetables and fruits' ||
      'vegetables' ||
      'fruits' ||
      'produce' => vegetablesAndFruits,
      'grains & flours' ||
      'grains and flours' ||
      'grains & flour' ||
      'grains' ||
      'flour' => grainsAndFlours,
      'other' || 'other ingredients' => otherIngredients,
      _ => otherIngredients,
    };
  }
}
