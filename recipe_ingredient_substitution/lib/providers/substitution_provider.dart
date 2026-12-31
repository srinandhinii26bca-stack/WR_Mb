import 'package:flutter/foundation.dart';

import '../core/constants/app_categories.dart';
import '../models/dietary_tag.dart';
import '../models/ingredient.dart';
import '../models/reverse_substitute_match.dart';
import '../models/saved_substitution_item.dart';
import '../models/substitution.dart';
import '../services/substitution_repository.dart';

class SubstitutionProvider extends ChangeNotifier {
  SubstitutionProvider(this._repository);

  final SubstitutionRepository _repository;

  List<Ingredient> _baseIngredients = const [];
  List<SavedSubstitutionItem> _customItems = const [];
  List<Ingredient> _ingredients = const [];
  String _searchQuery = '';
  String? _selectedCategory;
  final Set<DietaryTag> _activeFilters = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<Ingredient> get ingredients => _ingredients;
  String get searchQuery => _searchQuery;
  String? get selectedCategory => _selectedCategory;
  Set<DietaryTag> get activeFilters => Set.unmodifiable(_activeFilters);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<String> get categories {
    final set = <String>{for (final item in _ingredients) item.category};
    final list = set.toList()..sort();
    return list;
  }

  List<Ingredient> get filteredIngredients {
    final query = _searchQuery.trim().toLowerCase();
    final normalizedCategory = _selectedCategory != null
        ? AppCategories.normalize(_selectedCategory!)
        : null;
    return _ingredients.where((ingredient) {
      if (normalizedCategory != null &&
          AppCategories.normalize(ingredient.category) != normalizedCategory) {
        return false;
      }
      final matchesQuery =
          query.isEmpty ||
          ingredient.name.toLowerCase().contains(query) ||
          ingredient.category.toLowerCase().contains(query) ||
          ingredient.substitutions.any(
            (sub) => sub.name.toLowerCase().contains(query),
          );

      if (!matchesQuery) return false;
      if (_activeFilters.isEmpty) return true;

      return ingredient.substitutions.any(
        (sub) => _activeFilters.every(sub.dietaryTags.contains),
      );
    }).toList();
  }

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _baseIngredients = await _repository.loadIngredients();
      _rebuildMergedList();
    } catch (error) {
      _errorMessage = 'Failed to load substitution data.';
      debugPrint('SubstitutionProvider.initialize error: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void syncCustomSubstitutions(List<SavedSubstitutionItem> items) {
    if (listEquals(_customItems, items)) return;
    _customItems = List<SavedSubstitutionItem>.from(items);
    _rebuildMergedList();
    notifyListeners();
  }

  void _rebuildMergedList() {
    final mergedById = <String, Ingredient>{};
    for (final base in _baseIngredients) {
      mergedById[base.id] = base;
    }

    for (final item in _customItems) {
      final existing = mergedById[item.ingredientId];
      if (existing != null) {
        mergedById[item.ingredientId] = Ingredient(
          id: existing.id,
          name: existing.name,
          category: existing.category,
          defaultUnit: existing.defaultUnit,
          description: existing.description,
          substitutions: <Substitution>[
            item.substitution,
            ...existing.substitutions,
          ],
        );
      } else {
        mergedById[item.ingredientId] = Ingredient(
          id: item.ingredientId,
          name: item.ingredientName,
          category: item.category,
          defaultUnit: item.defaultUnit,
          description: 'Custom ingredient added by you.',
          substitutions: <Substitution>[item.substitution],
        );
      }
    }

    _ingredients = mergedById.values.toList();
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategory(String? category) {
    _selectedCategory = category != null
        ? AppCategories.normalize(category)
        : null;
    notifyListeners();
  }

  void toggleFilter(DietaryTag tag) {
    if (!_activeFilters.remove(tag)) {
      _activeFilters.add(tag);
    }
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = null;
    _activeFilters.clear();
    notifyListeners();
  }

  Ingredient? findById(String id) {
    for (final ingredient in _ingredients) {
      if (ingredient.id == id) return ingredient;
    }
    return null;
  }

  /// Finds the best matching ingredient for a free-text name (case-insensitive).
  Ingredient? findMatchingIngredient(String rawName) {
    final normalized = rawName.trim().toLowerCase();
    if (normalized.isEmpty) return null;

    for (final ingredient in _ingredients) {
      if (ingredient.name.toLowerCase() == normalized) return ingredient;
    }
    for (final ingredient in _ingredients) {
      final name = ingredient.name.toLowerCase();
      if (name.contains(normalized) || normalized.contains(name)) {
        return ingredient;
      }
    }
    return null;
  }

  /// Resolves a list of composite favorite keys (`ingredientId::subId`) into
  /// display-ready [SavedSubstitutionItem]s.
  List<SavedSubstitutionItem> resolveSubstitutionsByKeys(Set<String> keys) {
    final resolved = <SavedSubstitutionItem>[];
    for (final key in keys) {
      final parts = key.split('::');
      if (parts.length != 2) continue;
      final ingredient = findById(parts[0]);
      if (ingredient == null) continue;
      for (final sub in ingredient.substitutions) {
        if (sub.id == parts[1]) {
          resolved.add(
            SavedSubstitutionItem(
              ingredientId: ingredient.id,
              ingredientName: ingredient.name,
              category: ingredient.category,
              defaultUnit: ingredient.defaultUnit,
              substitution: sub,
              savedAt: sub.addedAt ?? DateTime.now(),
            ),
          );
          break;
        }
      }
    }
    return resolved;
  }

  /// Reverse-searches ingredient guides by substitute name to identify which
  /// original ingredients a substitute can replace.
  List<ReverseGuideMatch> searchGuidesBySubstitute(
    String rawQuery, {
    Set<DietaryTag> dietaryFilters = const {},
    String? categoryFilter,
  }) {
    final query = rawQuery.trim().toLowerCase();
    final normalizedCategory = categoryFilter != null
        ? AppCategories.normalize(categoryFilter)
        : null;
    final matches = <ReverseGuideMatch>[];

    for (final ingredient in _ingredients) {
      if (normalizedCategory != null &&
          AppCategories.normalize(ingredient.category) != normalizedCategory) {
        continue;
      }
      for (final sub in ingredient.substitutions) {
        if (dietaryFilters.isNotEmpty &&
            !dietaryFilters.every(sub.dietaryTags.contains)) {
          continue;
        }
        if (query.isEmpty || sub.name.toLowerCase().contains(query)) {
          matches.add(
            ReverseGuideMatch(ingredient: ingredient, substitution: sub),
          );
        }
      }
    }

    if (query.isEmpty) return matches;

    int rank(ReverseGuideMatch match) {
      final name = match.substitution.name.toLowerCase();
      if (name == query) return 0;
      if (name.startsWith(query)) return 1;
      return 2;
    }

    matches.sort((a, b) => rank(a).compareTo(rank(b)));
    return matches;
  }
}
