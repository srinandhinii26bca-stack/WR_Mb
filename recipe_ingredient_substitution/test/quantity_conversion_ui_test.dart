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
  testWidgets(
    'Quantity converter scales multiple alternatives and converts units live',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final savedProvider = SavedProvider(storage);

      await savedProvider.saveSubstitutionCard(
        existingId: 'card_conv_1',
        originalName: 'Buttermilk',
        category: AppCategories.dairyProducts,
        originalQuantity: '1 cup',
        substitutes: const [
          SubstituteOption(name: 'Plain Kefir', quantity: '1 cup'),
          SubstituteOption(
            name: 'Yogurt + Water',
            quantity: '3/4 cup yogurt + 1/4 cup water',
          ),
        ],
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
                    subs ??
                    SubstitutionProvider(const SubstitutionRepository());
                provider.syncCustomSubstitutions(saved.customSubstitutions);
                return provider;
              },
            ),
          ],
          child: const RecipeSubstitutionApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open the saved card detail screen
      await tester.dragUntilVisible(
        find.text('Buttermilk'),
        find.byType(ListView).first,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buttermilk'));
      await tester.pumpAndSettle();

      // Converter shows equivalents for 1 cup
      expect(find.text('Quantity Converter'), findsOneWidget);
      expect(find.textContaining('16 tbsp'), findsOneWidget);
      expect(find.textContaining('48 tsp'), findsOneWidget);
      expect(find.textContaining('240 g'), findsOneWidget);

      // Double the recipe quantity using 2× chip
      await tester.dragUntilVisible(
        find.widgetWithText(ChoiceChip, '2×'),
        find.byType(ListView).last,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, '2×'));
      await tester.pumpAndSettle();

      // Verify both alternatives scaled automatically
      await tester.dragUntilVisible(
        find.text('Yogurt + Water'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 cups → 2 cups'), findsOneWidget);
      expect(
        find.text('2 cups → 1 1/2 cup yogurt + 1/2 cup water'),
        findsOneWidget,
      );

      // Convert Option 1 directly into tablespoons and grams
      await tester.tap(find.widgetWithText(ChoiceChip, 'tbsp'));
      await tester.pumpAndSettle();
      expect(find.text('2 cups → 32 tbsp'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'g'));
      await tester.pumpAndSettle();
      expect(find.text('2 cups → 480 g'), findsOneWidget);
    },
  );
}
