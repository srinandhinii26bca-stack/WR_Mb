import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:recipe_ingredient_substitution/app.dart';
import 'package:recipe_ingredient_substitution/providers/app_settings_provider.dart';
import 'package:recipe_ingredient_substitution/providers/saved_provider.dart';
import 'package:recipe_ingredient_substitution/providers/substitution_provider.dart';
import 'package:recipe_ingredient_substitution/services/local_storage_service.dart';
import 'package:recipe_ingredient_substitution/services/substitution_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Save Substitution Card validates required fields, duplicate names, cancel dialog, and saves',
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

      await tester.tap(find.text('Save Substitution Card'));
      await tester.pumpAndSettle();
      expect(find.text('New Substitution Card'), findsOneWidget);

      // Empty submit should show validation errors
      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();
      expect(
        find.text('Original ingredient name is required.'),
        findsOneWidget,
      );

      // Clear SnackBar so bottom buttons aren't obscured later
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Fill original ingredient and duplicate substitute names
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Original ingredient name *'),
        'Sour Cream',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Substitute name *').first,
        'Greek Yogurt',
      );
      await tester.dragUntilVisible(
        find.text('Add Another Substitute'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Another Substitute'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Substitute name *').last,
        'greek yogurt',
      );
      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();
      expect(
        find.text('Each substitute ingredient must have a unique name.'),
        findsOneWidget,
      );

      // Cancel with unsaved edits should show confirmation dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep Editing'));
      await tester.pumpAndSettle();

      // Fix duplicate name, add cooking note, and save card
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Substitute name *').last,
        'Cottage Cheese',
      );
      await tester.dragUntilVisible(
        find.widgetWithText(TextFormField, 'Taste differences'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Taste differences'),
        'Slightly tangier and creamier.',
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Card'));
      await tester.pumpAndSettle();

      // Saved structured card appears on dashboard with all 3 sections
      expect(find.text('Substitution Cards'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('Sour Cream'),
        find.byType(ListView).first,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sour Cream'), findsOneWidget);
      expect(find.text('Greek Yogurt'), findsOneWidget);
      expect(find.text('Cottage Cheese'), findsOneWidget);

      // Tap card to open full Substitution Details view
      await tester.tap(find.text('Sour Cream'));
      await tester.pumpAndSettle();
      expect(find.text('Substitution Details'), findsOneWidget);
      expect(find.textContaining('Created on '), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('Available Replacements'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(find.text('Available Replacements'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('Cottage Cheese'),
        find.byType(ListView).last,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(find.text('Greek Yogurt'), findsOneWidget);
      expect(find.text('Cottage Cheese'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('Slightly tangier and creamier.'),
        find.byType(ListView).last,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(find.text('Slightly tangier and creamier.'), findsOneWidget);

      // Go back to Home and test instant search by original ingredient
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 1200),
        2000,
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'sour');
      await tester.pumpAndSettle();
      expect(find.text('Saved Substitute Cards'), findsOneWidget);
      expect(find.text('Sour Cream'), findsOneWidget);
      expect(find.text('Greek Yogurt'), findsOneWidget);

      // Switch to By Substitute mode and search by substitute ingredient
      await tester.tap(find.text('By Substitute'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'greek yogurt');
      await tester.pumpAndSettle();
      expect(find.textContaining('Saved Cards Using'), findsOneWidget);
      expect(find.text('Greek Yogurt'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains('Replaces Sour Cream'),
        ),
        findsOneWidget,
      );

      // Clear search restores dashboard
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Total Saved Substitutions'), findsOneWidget);
    },
  );
}
