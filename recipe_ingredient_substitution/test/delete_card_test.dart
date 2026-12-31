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
    'Delete substitution card prompts confirmation, keeps card on cancel, and deletes on confirm',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);
      final savedProvider = SavedProvider(storage);

      await savedProvider.saveSubstitutionCard(
        existingId: 'card_delete_1',
        originalName: 'Heavy Cream',
        category: 'Dairy',
        substitutes: const [
          SubstituteOption(name: 'Coconut Cream', quantity: '1 cup'),
          SubstituteOption(name: 'Evaporated Milk', quantity: '1 cup'),
        ],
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

      // Open popup menu on the card and choose Delete card
      await tester.dragUntilVisible(
        find.byTooltip('Card actions'),
        find.byType(ListView).first,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Card actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete card'));
      await tester.pumpAndSettle();

      // Confirmation dialog prevents accidental deletion
      expect(find.text('Delete substitution card?'), findsOneWidget);
      expect(find.textContaining('2 substitutes'), findsOneWidget);

      // Tapping Cancel keeps the card intact
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(savedProvider.substitutionCards, hasLength(1));
      expect(find.text('Heavy Cream'), findsOneWidget);

      // Re-open menu and confirm deletion
      await tester.tap(find.byTooltip('Card actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete card'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(savedProvider.substitutionCards, isEmpty);
      expect(find.text('Deleted card for "Heavy Cream".'), findsOneWidget);
      expect(find.text('Heavy Cream'), findsNothing);
    },
  );
}
