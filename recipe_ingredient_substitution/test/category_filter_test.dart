import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:recipe_ingredient_substitution/app.dart';
import 'package:recipe_ingredient_substitution/core/constants/app_categories.dart';
import 'package:recipe_ingredient_substitution/models/substitution_card_record.dart';
import 'package:recipe_ingredient_substitution/providers/app_settings_provider.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/providers/substitution_provider.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:recipe_ingredient_substitution/services/substitution_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('AppCategories defines all 8 categories and normalizes aliases', () {
    expect(AppCategories.all, hasLength(8));
    expect(
      AppCategories.normalize('daily products'),
      AppCategories.dairyProducts,
    );
    expect(AppCategories.normalize('Fats & Oils'), AppCategories.oilsAndFats);
    expect(
      AppCategories.normalize('Baking'),
      AppCategories.bakingIngredients,
    );
    expect(AppCategories.normalize('sweetners'), AppCategories.sweeteners);
    expect(
      AppCategories.normalize('Spices & Herbs'),
      AppCategories.spicesAndSeasonings,
    );
    expect(
      AppCategories.normalize('Vegetables'),
      AppCategories.vegetablesAndFruits,
    );
    expect(
      AppCategories.normalize('Grains & Flour'),
      AppCategories.grainsAndFlours,
    );
    expect(AppCategories.normalize('Other'), AppCategories.otherIngredients);
  });

  testWidgets('Users can filter saved substitution cards by category', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final savedProvider = SavedProvider(storage);

    await savedProvider.saveSubstitutionCard(
      originalName: 'Heavy Cream',
      category: AppCategories.dairyProducts,
      substitutes: const [SubstituteOption(name: 'Coconut Cream')],
    );
    await savedProvider.saveSubstitutionCard(
      originalName: 'White Sugar',
      category: AppCategories.sweeteners,
      substitutes: const [SubstituteOption(name: 'Maple Syrup')],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettingsProvider(storage)),
          ChangeNotifierProvider.value(value: savedProvider),
          ChangeNotifierProxyProvider<SavedProvider, SubstitutionProvider>(
            create: (context) =>
                SubstitutionProvider(const SubstitutionRepository())
                  ..syncCustomSubstitutions(
                    context.read<SavedProvider>().customSubstitutions,
                  )
                  ..initialize(),
            update: (_, saved, subs) {
              final provider =
                  subs ?? SubstitutionProvider(const SubstitutionRepository());
              provider.syncCustomSubstitutions(saved.customSubstitutions);
              return provider;
            },
          ),
        ],
        child: const RecipeSubstitutionApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open My Substitutions -> Cards tab
    await tester.tap(find.text('My Subs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cards (2)'));
    await tester.pumpAndSettle();

    // Verify both cards are present inside the scrollable view
    final mainScroll = find.byType(CustomScrollView).first;
    expect(find.text('White Sugar'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Heavy Cream'),
      mainScroll,
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    expect(find.text('Heavy Cream'), findsOneWidget);

    // Scroll back to top so the category filter bar is visible
    await tester.fling(mainScroll, const Offset(0, 1200), 2000);
    await tester.pumpAndSettle();

    // Filter to Dairy Products
    await tester.tap(find.widgetWithText(ChoiceChip, 'Dairy Products'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Heavy Cream'),
      mainScroll,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(find.text('Heavy Cream'), findsOneWidget);
    expect(find.text('White Sugar'), findsNothing);

    // Scroll back up to category bar and filter to Sweeteners
    await tester.fling(mainScroll, const Offset(0, 1200), 2000);
    await tester.pumpAndSettle();
    final categoryBarList = find.byType(ListView).first;
    await tester.dragUntilVisible(
      find.widgetWithText(ChoiceChip, 'Sweeteners'),
      categoryBarList,
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sweeteners'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('White Sugar'),
      mainScroll,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(find.text('White Sugar'), findsOneWidget);
    expect(find.text('Heavy Cream'), findsNothing);

    // Scroll back up, reset filter, and verify both cards are shown again
    await tester.fling(mainScroll, const Offset(0, 1200), 2000);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset filters'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('White Sugar'),
      mainScroll,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(find.text('White Sugar'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Heavy Cream'),
      mainScroll,
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    expect(find.text('Heavy Cream'), findsOneWidget);
  });
}
