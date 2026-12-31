/// SQLite schema definitions, table/column constants, and seed categories.
abstract final class DatabaseSchema {
  static const String databaseName = 'recipe_substitution.db';
  static const int databaseVersion = 1;

  // Tables
  static const String tableCategories = 'categories';
  static const String tableSubstitutionCards = 'substitution_cards';
  static const String tableOriginalIngredients = 'original_ingredients';
  static const String tableSubstituteIngredients = 'substitute_ingredients';
  static const String tableCookingNotes = 'cooking_notes';
  static const String tableCustomSubstitutions = 'custom_substitutions';
  static const String tableFavoriteItems = 'favorite_items';

  // Default culinary categories seeded on first launch
  static const List<String> seedCategories = [
    'Dairy',
    'Baking',
    'Grains & Flour',
    'Fats & Oils',
    'Sweeteners',
    'Spices & Herbs',
    'Protein',
    'Vegetables',
    'Sauces & Condiments',
    'Other',
  ];

  static const List<String> createTableStatements = [
    '''
    CREATE TABLE $tableCategories (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE
    )
    ''',
    '''
    CREATE TABLE $tableSubstitutionCards (
      id TEXT PRIMARY KEY,
      category_id INTEGER NOT NULL,
      is_favorite INTEGER NOT NULL DEFAULT 0,
      dietary_tags TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (category_id) REFERENCES $tableCategories(id) ON DELETE RESTRICT
    )
    ''',
    '''
    CREATE TABLE $tableOriginalIngredients (
      id TEXT PRIMARY KEY,
      card_id TEXT UNIQUE,
      name TEXT NOT NULL,
      category_id INTEGER NOT NULL,
      quantity TEXT,
      added_at TEXT NOT NULL,
      FOREIGN KEY (card_id) REFERENCES $tableSubstitutionCards(id) ON DELETE CASCADE,
      FOREIGN KEY (category_id) REFERENCES $tableCategories(id) ON DELETE RESTRICT
    )
    ''',
    '''
    CREATE TABLE $tableSubstituteIngredients (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      card_id TEXT NOT NULL,
      name TEXT NOT NULL,
      quantity TEXT,
      sort_order INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (card_id) REFERENCES $tableSubstitutionCards(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE $tableCookingNotes (
      id TEXT PRIMARY KEY,
      card_id TEXT UNIQUE,
      ingredient_id TEXT NOT NULL DEFAULT '',
      ingredient_name TEXT NOT NULL,
      substitution_name TEXT NOT NULL DEFAULT '',
      experience TEXT NOT NULL DEFAULT '',
      preparation_instructions TEXT NOT NULL DEFAULT '',
      taste_difference TEXT NOT NULL DEFAULT '',
      texture_changes TEXT NOT NULL DEFAULT '',
      other_observations TEXT NOT NULL DEFAULT '',
      rating INTEGER,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (card_id) REFERENCES $tableSubstitutionCards(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE $tableCustomSubstitutions (
      id TEXT PRIMARY KEY,
      ingredient_id TEXT NOT NULL,
      ingredient_name TEXT NOT NULL,
      category_id INTEGER NOT NULL,
      default_unit TEXT NOT NULL,
      substitute_name TEXT NOT NULL,
      replacement_quantity TEXT NOT NULL,
      best_for TEXT NOT NULL DEFAULT '',
      notes TEXT NOT NULL DEFAULT '',
      dietary_tags TEXT NOT NULL DEFAULT '',
      confidence TEXT NOT NULL DEFAULT 'Medium',
      is_favorite INTEGER NOT NULL DEFAULT 0,
      saved_at TEXT NOT NULL,
      FOREIGN KEY (category_id) REFERENCES $tableCategories(id) ON DELETE RESTRICT
    )
    ''',
    '''
    CREATE TABLE $tableFavoriteItems (
      item_key TEXT PRIMARY KEY,
      item_type TEXT NOT NULL,
      created_at TEXT NOT NULL
    )
    ''',
  ];

  static const List<String> createIndexStatements = [
    'CREATE INDEX idx_original_ingredients_name ON $tableOriginalIngredients(name)',
    'CREATE INDEX idx_substitute_ingredients_name ON $tableSubstituteIngredients(name)',
    'CREATE INDEX idx_substitution_cards_favorite ON $tableSubstitutionCards(is_favorite)',
    'CREATE INDEX idx_cooking_notes_ingredient_id ON $tableCookingNotes(ingredient_id)',
  ];
}
