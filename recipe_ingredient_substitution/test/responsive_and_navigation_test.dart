import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:recipe_ingredient_substitution/app.dart';
import 'package:recipe_ingredient_substitution/core/constants/app_categories.dart';
import 'package:recipe_ingredient_substitution/models/dietary_tag.dart';
import 'package:recipe_ingredient_substitution/models/substitution_card_record.dart';
import 'package:recipe_ingredient_substitution/providers/app_settings_provider.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/providers/substitution_provider.dart';
import 'package:recipe_ingredient_substitution/routes/app_routes.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:recipe_ingredient_substitution/services/substitution_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const screenSizes = <String, Size>{
    'compact Android (320x568)': Size(320, 568),
    'standard Android (360x780)': Size(360, 780),
    'large Android (412x915)': Size(412, 915),
    'landscape phone (915x412)': Size(915, 412),
    'Android tablet (800x1280)': Size(800, 1280),
  };

  Future<void> pumpFullApp(
    WidgetTester tester, {
    required Size size,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final savedProvider = SavedProvider(storage);

    await savedProvider.saveSubstitutionCard(
      existingId: 'resp_card_1',
      originalName: 'Buttermilk',
      category: AppCategories.dairyProducts,
      originalQuantity: '1 cup',
      substitutes: const [
        SubstituteOption(
          name: 'Plain Yogurt + Water',
          quantity: '3/4 cup yogurt + 1/4 cup water',
        ),
        SubstituteOption(name: 'Milk + Lemon Juice', quantity: '1 cup + 1 tbsp'),
      ],
      experience: 'Great in weekend pancakes.',
      tasteDifference: 'Mild tang.',
      rating: 5,
      dietaryTags: const [DietaryTag.vegetarian, DietaryTag.glutenFree],
      isFavorite: true,
      usageCount: 3,
    );

    await savedProvider.addOriginalIngredient(
      name: 'Brown Sugar',
      category: AppCategories.sweeteners,
      quantity: '1/2 cup',
    );

    await savedProvider.saveCookingNote(
      ingredientId: 'buttermilk',
      ingredientName: 'Buttermilk',
      substitutionName: 'Milk + Lemon Juice',
      experience: 'Worked smoothly.',
      preparationInstructions: 'Let sit 8 minutes.',
      rating: 4,
    );

    final substitutionProvider = SubstitutionProvider(
      const SubstitutionRepository(),
    );
    await tester.runAsync(() => substitutionProvider.initialize());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettingsProvider(storage)),
          ChangeNotifierProvider.value(value: savedProvider),
          ChangeNotifierProvider.value(
            value: substitutionProvider
              ..syncCustomSubstitutions(savedProvider.customSubstitutions),
          ),
        ],
        child: const RecipeSubstitutionApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final entry in screenSizes.entries) {
    testWidgets('No layout overflows on ${entry.key} across all tabs', (
      tester,
    ) async {
      await pumpFullApp(tester, size: entry.value);

      // Home tab
      expect(tester.takeException(), isNull);

      // My Substitutions tab (All + Cards + By Substitute)
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('My Subs'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Cards (1)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('By Substitute'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Favourites tab (Favourites + Notes + Recent)
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Favourites'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Notes (1)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Settings tab
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Settings'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Push Backup & Export screen and let async file list settle cleanly
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.pushNamed(AppRoutes.backupRestore);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  }
}
