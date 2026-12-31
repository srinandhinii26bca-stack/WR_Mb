import 'package:material_ui/material_ui.dart';

import '../models/ingredient.dart';
import '../screens/add/add_substitution_screen.dart';
import '../screens/detail/ingredient_detail_screen.dart';

abstract final class AppRoutes {
  static const String home = '/';
  static const String ingredientDetail = '/ingredient-detail';
  static const String addSubstitution = '/add-substitution';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case ingredientDetail:
        final ingredient = settings.arguments;
        if (ingredient is Ingredient) {
          return MaterialPageRoute<void>(
            builder: (_) => IngredientDetailScreen(ingredient: ingredient),
            settings: settings,
          );
        }
        return MaterialPageRoute<void>(
          builder: (_) => const Scaffold(
            body: Center(child: Text('Ingredient not found.')),
          ),
        );
      case addSubstitution:
        return MaterialPageRoute<bool>(
          builder: (_) => const AddSubstitutionScreen(),
          settings: settings,
        );
      default:
        return null;
    }
  }
}
