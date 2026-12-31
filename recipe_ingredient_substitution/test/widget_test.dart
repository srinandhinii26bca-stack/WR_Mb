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

      // Scroll back up and add a custom substitution (also marked favourite)
      await tester.drag(find.byType(ListView).first, const Offset(0, 320));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Add Substitution'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ingredient name'),
        'Heavy Cream',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Substitute name'),
        'Coconut Cream',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Replacement ratio'),
        '1 cup chilled coconut cream',
      );
      await tester.dragUntilVisible(
        find.text('Save Substitution'),
        find.byType(ListView).last,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Substitution'));
      await tester.pumpAndSettle();

      // Unique count should be 1 (not double-counted as 2)
      expect(find.text('1'), findsWidgets);
      expect(find.text('1 favourite  •  1 custom added'), findsOneWidget);
      expect(find.text('Heavy Cream'), findsWidgets);
      expect(find.text('Coconut Cream'), findsWidgets);

      // Check smooth bottom navigation across all 4 sections
      await tester.tap(find.text('My Subs'));
      await tester.pumpAndSettle();
      expect(find.text('My Substitutions'), findsOneWidget);
      expect(find.text('My Custom (1)'), findsOneWidget);

      await tester.tap(find.text('Favourites'));
      await tester.pumpAndSettle();
      expect(find.text('Favourites (1)'), findsOneWidget);
      expect(find.text('Recent (0)'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.dark_mode_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Offline Dataset'), findsOneWidget);

      // Navigate back to Home and test Add Original Ingredient form
      await tester.tap(find.text('Home'));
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
