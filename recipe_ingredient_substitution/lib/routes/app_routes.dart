import 'package:material_ui/material_ui.dart';

import '../models/ingredient.dart';
import '../screens/add/add_original_ingredient_screen.dart';
import '../screens/add/add_substitution_screen.dart';
import '../screens/cards/save_substitution_card_screen.dart';
import '../screens/cards/substitution_card_detail_screen.dart';
import '../screens/detail/ingredient_detail_screen.dart';
import '../screens/notes/add_cooking_note_screen.dart';
import '../screens/settings/backup_restore_screen.dart';
import '../models/substitution_card_record.dart';

abstract final class AppRoutes {
  static const String home = '/';
  static const String ingredientDetail = '/ingredient-detail';
  static const String addSubstitution = '/add-substitution';
  static const String addOriginalIngredient = '/add-original-ingredient';
  static const String addCookingNote = '/add-cooking-note';
  static const String saveSubstitutionCard = '/save-substitution-card';
  static const String substitutionCardDetail = '/substitution-card-detail';
  static const String backupRestore = '/backup-restore';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case ingredientDetail:
        final ingredient = settings.arguments;
        if (ingredient is Ingredient) {
          return _buildSmoothRoute<void>(
            page: IngredientDetailScreen(ingredient: ingredient),
            settings: settings,
          );
        }
        return _buildSmoothRoute<void>(
          page: const Scaffold(
            body: Center(child: Text('Ingredient not found.')),
          ),
          settings: settings,
        );
      case addSubstitution:
        final arg = settings.arguments;
        return _buildSmoothRoute<bool>(
          page: AddSubstitutionScreen(
            initialIngredient: arg is Ingredient ? arg : null,
          ),
          settings: settings,
        );
      case addOriginalIngredient:
        return _buildSmoothRoute<dynamic>(
          page: const AddOriginalIngredientScreen(),
          settings: settings,
        );
      case addCookingNote:
        final arg = settings.arguments;
        return _buildSmoothRoute<dynamic>(
          page: AddCookingNoteScreen(
            args: arg is CookingNoteRouteArgs ? arg : null,
          ),
          settings: settings,
        );
      case saveSubstitutionCard:
        final arg = settings.arguments;
        return _buildSmoothRoute<SubstitutionCardRecord?>(
          page: SaveSubstitutionCardScreen(
            existingCard: arg is SubstitutionCardRecord ? arg : null,
          ),
          settings: settings,
        );
      case substitutionCardDetail:
        final arg = settings.arguments;
        if (arg is SubstitutionCardRecord) {
          return _buildSmoothRoute<void>(
            page: SubstitutionCardDetailScreen(initialCard: arg),
            settings: settings,
          );
        }
        return _buildSmoothRoute<void>(
          page: const Scaffold(
            body: Center(child: Text('Substitution card not found.')),
          ),
          settings: settings,
        );
      case backupRestore:
        return _buildSmoothRoute<void>(
          page: const BackupRestoreScreen(),
          settings: settings,
        );
      default:
        return null;
    }
  }

  static Route<T> _buildSmoothRoute<T>({
    required Widget page,
    required RouteSettings settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.05, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}
