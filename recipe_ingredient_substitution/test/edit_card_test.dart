import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:recipe_ingredient_substitution/app.dart';
import 'package:recipe_ingredient_substitution/models/dietary_tag.dart';
import 'package:recipe_ingredient_substitution/models/substitution_card_record.dart';
import 'package:recipe_ingredient_substitution/providers/app_settings_provider.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/providers/substitution_provider.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:recipe_ingredient_substitution/services/substitution_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Users can edit original ingredient, substitutes, quantities, and cooking notes on an existing card',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final savedProvider = SavedProvider(storage);

      final createdAt = DateTime(2026, 12, 20, 9, 30);
      await savedProvider.saveSubstitutionCard(
        existingId: 'card_edit_test',
        existingCreatedAt: createdAt,
        originalName: 'Buttermilk',
        category: 'Dairy',
        originalQuantity: '1 cup',
        substitutes: const [
          SubstituteOption(
            name: 'Milk + Lemon Juice',
            quantity: '1 cup milk + 1 tbsp lemon',
          ),
          SubstituteOption(name: 'Plain Yogurt'),
        ],
        experience: 'Worked well in pancakes.',
        preparationInstructions: 'Wait 5 minutes.',
        tasteDifference: 'Mild tang.',
        dietaryTags: const [DietaryTag.vegetarian],
        isFavorite: true,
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

      // Open the saved card's detail screen from Home
      await tester.dragUntilVisible(
        find.text('Buttermilk'),
        find.byType(ListView).first,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buttermilk'));
      await tester.pumpAndSettle();
      expect(find.text('Substitution Details'), findsOneWidget);

      // Tap Edit Card button in bottom bar
      await tester.tap(find.text('Edit Card'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Substitution Card'), findsOneWidget);

      // Verify prefilled fields and edit original ingredient name + quantity
      expect(find.text('Buttermilk'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Original ingredient name *'),
        'Cultured Buttermilk',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Quantity (optional)'),
        '1 1/2 cups',
      );

      // Edit first substitute name and quantity
      await tester.dragUntilVisible(
        find.widgetWithText(TextFormField, 'Substitute name *').first,
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Substitute name *').first,
        'Oat Milk + Apple Cider Vinegar',
      );
      await tester.enterText(
        find
            .widgetWithText(TextFormField, 'Replacement quantity (optional)')
            .first,
        '1 1/2 cups + 1.5 tbsp vinegar',
      );

      // Edit cooking notes
      await tester.dragUntilVisible(
        find.widgetWithText(TextFormField, 'Taste differences'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Taste differences'),
        'Subtly sweet and nicely tangy.',
      );

      // Save changes and verify live update on the detail screen
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('Substitution Details'), findsOneWidget);
      expect(find.text('Cultured Buttermilk'), findsOneWidget);
      expect(find.text('Qty: 1 1/2 cups'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('Oat Milk + Apple Cider Vinegar'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(find.text('Oat Milk + Apple Cider Vinegar'), findsOneWidget);
      expect(
        find.text('1 1/2 cups → 1 1/2 cups + 1.5 tbsp vinegar'),
        findsOneWidget,
      );
      await tester.dragUntilVisible(
        find.text('Subtly sweet and nicely tangy.'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(find.text('Subtly sweet and nicely tangy.'), findsOneWidget);

      // Verify creation date was preserved and ID stayed identical
      expect(savedProvider.substitutionCards, hasLength(1));
      expect(savedProvider.substitutionCards.first.id, 'card_edit_test');
      expect(savedProvider.substitutionCards.first.createdAt, createdAt);
    },
  );
}
