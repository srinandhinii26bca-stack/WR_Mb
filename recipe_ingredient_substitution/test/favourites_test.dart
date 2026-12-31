import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:recipe_ingredient_substitution/app.dart';
import 'package:recipe_ingredient_substitution/models/substitution_card_record.dart';
import 'package:recipe_ingredient_substitution/providers/app_settings_provider.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/providers/substitution_provider.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:recipe_ingredient_substitution/services/substitution_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Dedicated Favourites screen displays pinned cards, filters live, and supports Undo on unfavourite',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final savedProvider = SavedProvider(storage);

      await savedProvider.saveSubstitutionCard(
        existingId: 'fav_card_1',
        originalName: 'Buttermilk',
        category: 'Dairy',
        substitutes: const [SubstituteOption(name: 'Milk + Lemon')],
        isFavorite: true,
      );
      await savedProvider.saveSubstitutionCard(
        existingId: 'non_fav_card_2',
        originalName: 'Butter',
        category: 'Fats & Oils',
        substitutes: const [SubstituteOption(name: 'Olive Oil')],
        isFavorite: false,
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

      // Switch to dedicated Favourites tab
      await tester.tap(find.text('Favourites'));
      await tester.pumpAndSettle();

      expect(find.text('Favourites (1)'), findsOneWidget);
      expect(find.text('Favourite Substitution Cards'), findsOneWidget);
      expect(find.text('Buttermilk'), findsOneWidget);
      expect(find.text('Butter'), findsNothing);

      // Search inside favourites
      await tester.enterText(
        find.widgetWithText(TextField, 'Search your favourites...'),
        'oil',
      );
      await tester.pumpAndSettle();
      expect(find.text('No matching favourites'), findsOneWidget);

      await tester.tap(find.text('Reset Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Buttermilk'), findsOneWidget);

      // Unfavourite shows Undo SnackBar and empty state
      await tester.tap(find.byTooltip('Remove from favourites'));
      await tester.pumpAndSettle();
      expect(find.text('Favourites (0)'), findsOneWidget);
      expect(find.text('Removed "Buttermilk" from favourites.'), findsOneWidget);

      // Tap Undo to restore card to Favourites
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Favourites (1)'), findsOneWidget);
      expect(find.text('Buttermilk'), findsOneWidget);
    },
  );
}
