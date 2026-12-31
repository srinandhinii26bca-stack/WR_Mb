import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:recipe_ingredient_substitution/app.dart';
import 'package:recipe_ingredient_substitution/providers/app_settings_provider.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/providers/substitution_provider.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:recipe_ingredient_substitution/services/substitution_repository.dart';
import 'package:recipe_ingredient_substitution/widgets/app_logo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Dashboard displays all sections and updates live when adding a substitution',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AppSettingsProvider(storage)),
            ChangeNotifierProvider(create: (_) => SavedProvider(storage)),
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

      // Dashboard header, logo, search bar, KPI count, and add CTA
      expect(find.byType(AppLogo), findsOneWidget);
      expect(find.text('Recipe Ingredient Substitution'), findsOneWidget);
      expect(find.text('Total Saved Substitutions'), findsOneWidget);
      expect(find.text('0'), findsWidgets);
      expect(find.text('Add Substitution'), findsWidgets);
      expect(find.text('Recently Added'), findsOneWidget);

      // Scroll to verify Favourite Substitutions section is present
      await tester.drag(find.byType(ListView).first, const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(find.text('Favourite Substitutions'), findsOneWidget);

      // Scroll back up and add multiple substitutes (one with qty, one without)
      await tester.drag(find.byType(ListView).first, const Offset(0, 320));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Add Substitution'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ingredient name'),
        'Heavy Cream',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Substitute name').first,
        'Coconut Cream',
      );
      await tester.enterText(
        find
            .widgetWithText(TextFormField, 'Replacement quantity (optional)')
            .first,
        '1 cup chilled coconut cream',
      );

      // Add a second substitute without filling optional replacement quantity
      await tester.dragUntilVisible(
        find.text('Add Another Substitute'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Another Substitute'));
      await tester.pumpAndSettle();

      expect(find.text('Substitute #2'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Substitute name').last,
        'Greek Yogurt + Milk',
      );

      await tester.dragUntilVisible(
        find.text('Save 2 Substitutes'),
        find.byType(ListView).last,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save 2 Substitutes'));
      await tester.pumpAndSettle();

      // Unique saved count should be 2 (not double-counted as 4)
      expect(find.text('2'), findsWidgets);
      expect(find.text('2 favourites  •  2 custom added'), findsOneWidget);

      await tester.drag(find.byType(ListView).first, const Offset(0, -240));
      await tester.pumpAndSettle();
      expect(find.text('Greek Yogurt + Milk'), findsWidgets);
      expect(find.text('1 cup → As needed'), findsWidgets);
      expect(find.text('Coconut Cream'), findsWidgets);

      // Check smooth bottom navigation across all 4 sections
      await tester.tap(find.text('My Subs'));
      await tester.pumpAndSettle();
      expect(find.text('My Substitutions'), findsOneWidget);
      expect(find.text('My Custom (2)'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Favourites'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Favourites (2)'), findsOneWidget);
      expect(find.text('Notes (0)'), findsOneWidget);
      expect(find.text('Recent (0)'), findsOneWidget);

      // Add a cooking note from the Notes tab
      await tester.tap(find.text('Notes (0)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Cooking Note'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ingredient name'),
        'Buttermilk',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Substitute used (optional)'),
        'Milk + Lemon Juice',
      );
      await tester.dragUntilVisible(
        find.widgetWithText(TextFormField, 'Taste differences'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Taste differences'),
        'Milder tang, still delicious.',
      );
      await tester.dragUntilVisible(
        find.text('Save Cooking Note'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      // Let any previous floating SnackBar dismiss so it doesn't obscure the button.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Cooking Note'));
      await tester.pumpAndSettle();

      expect(find.text('Notes (1)'), findsOneWidget);
      expect(find.text('Milder tang, still delicious.'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.dark_mode_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Local SQLite Database'), findsOneWidget);

      // Navigate back to Home and test Add Original Ingredient form
      await tester.tap(find.text('Home'));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Add Missing Original Ingredient'),
        find.byType(ListView).first,
        const Offset(0, -180),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Missing Original Ingredient'));
      await tester.pumpAndSettle();
      expect(find.text('Add Original Ingredient'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ingredient name'),
        'Brown Sugar',
      );
      await tester.tap(find.text('1 cup'));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Save Missing Ingredient'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Missing Ingredient'));
      await tester.pumpAndSettle();

      expect(find.text('Missing Ingredients'), findsOneWidget);
      expect(find.text('Brown Sugar'), findsOneWidget);
      expect(find.text('1 cup'), findsOneWidget);
    },
  );
}
