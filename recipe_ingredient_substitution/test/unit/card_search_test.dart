import 'package:flutter_test/flutter_test.dart';
import 'package:recipe_ingredient_substitution/models/dietary_tag.dart';
import 'package:recipe_ingredient_substitution/models/substitution_card_record.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'searchSubstitutionCards prioritizes exact and prefix original ingredient matches',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final provider = SavedProvider(LocalStorageService(prefs));

      await provider.saveSubstitutionCard(
        originalName: 'Sweetened Milk',
        category: 'Dairy',
        substitutes: const [SubstituteOption(name: 'Coconut Milk')],
        dietaryTags: const [DietaryTag.glutenFree],
      );
      await provider.saveSubstitutionCard(
        originalName: 'Milk',
        category: 'Dairy',
        substitutes: const [SubstituteOption(name: 'Oat Milk')],
        dietaryTags: const [DietaryTag.vegan, DietaryTag.dairyFree],
      );
      await provider.saveSubstitutionCard(
        originalName: 'Milk Powder',
        category: 'Dairy',
        substitutes: const [SubstituteOption(name: 'Soy Milk Powder')],
        dietaryTags: const [DietaryTag.vegan, DietaryTag.dairyFree],
      );
      await provider.saveSubstitutionCard(
        originalName: 'Cream',
        category: 'Dairy',
        substitutes: const [SubstituteOption(name: 'Milk + Butter')],
        dietaryTags: const [DietaryTag.glutenFree],
      );

      final ranked = provider.searchSubstitutionCards('milk');
      expect(
        ranked.map((card) => card.originalName).toList(),
        equals(['Milk', 'Milk Powder', 'Sweetened Milk', 'Cream']),
      );

      final veganOnly = provider.searchSubstitutionCards(
        'milk',
        dietaryFilters: {DietaryTag.vegan},
      );
      expect(
        veganOnly.map((card) => card.originalName).toList(),
        equals(['Milk', 'Milk Powder']),
      );
    },
  );

  test(
    'searchCardsBySubstitute identifies original ingredients a substitute replaces',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final provider = SavedProvider(LocalStorageService(prefs));

      await provider.saveSubstitutionCard(
        originalName: 'Sour Cream',
        category: 'Dairy',
        substitutes: const [
          SubstituteOption(name: 'Greek Yogurt', quantity: '1 cup'),
        ],
        dietaryTags: const [DietaryTag.glutenFree],
      );
      await provider.saveSubstitutionCard(
        originalName: 'Heavy Cream',
        category: 'Dairy',
        substitutes: const [
          SubstituteOption(name: 'Greek Yogurt + Milk', quantity: '1 cup'),
        ],
        dietaryTags: const [DietaryTag.glutenFree],
      );
      await provider.saveSubstitutionCard(
        originalName: 'Egg',
        category: 'Baking',
        substitutes: const [
          SubstituteOption(name: 'Applesauce', quantity: '1/4 cup'),
        ],
        dietaryTags: const [DietaryTag.vegan, DietaryTag.eggFree],
      );

      final matches = provider.searchCardsBySubstitute('greek yogurt');
      expect(matches, hasLength(2));
      expect(
        matches.map((m) => m.card.originalName).toList(),
        equals(['Sour Cream', 'Heavy Cream']),
      );
      expect(matches.first.substitute.name, 'Greek Yogurt');
    },
  );
}
