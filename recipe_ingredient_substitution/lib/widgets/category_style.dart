import 'package:material_ui/material_ui.dart';

import '../core/constants/app_categories.dart';
import '../core/theme/app_colors.dart';
import '../models/dietary_tag.dart';

class CategoryStyle {
  const CategoryStyle({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  static CategoryStyle forCategory(String category) {
    return switch (AppCategories.normalize(category)) {
      AppCategories.dairyProducts => const CategoryStyle(
        icon: Icons.water_drop_outlined,
        color: AppColors.dairyTint,
      ),
      AppCategories.oilsAndFats => const CategoryStyle(
        icon: Icons.opacity,
        color: AppColors.oilTint,
      ),
      AppCategories.bakingIngredients => const CategoryStyle(
        icon: Icons.bakery_dining_outlined,
        color: AppColors.bakingTint,
      ),
      AppCategories.sweeteners => const CategoryStyle(
        icon: Icons.hive_outlined,
        color: AppColors.saffron,
      ),
      AppCategories.spicesAndSeasonings => const CategoryStyle(
        icon: Icons.eco_outlined,
        color: AppColors.herbGreen,
      ),
      AppCategories.vegetablesAndFruits => const CategoryStyle(
        icon: Icons.grass_outlined,
        color: Color(0xFF4B8B3B),
      ),
      AppCategories.grainsAndFlours => const CategoryStyle(
        icon: Icons.grain,
        color: AppColors.grainTint,
      ),
      _ => const CategoryStyle(
        icon: Icons.restaurant_outlined,
        color: Color(0xFF7B6B5A),
      ),
    };
  }

  static IconData iconForDietaryTag(DietaryTag tag) {
    return switch (tag) {
      DietaryTag.vegan => Icons.eco_outlined,
      DietaryTag.vegetarian => Icons.spa_outlined,
      DietaryTag.dairyFree => Icons.no_drinks_outlined,
      DietaryTag.glutenFree => Icons.grain,
      DietaryTag.eggFree => Icons.egg_outlined,
      DietaryTag.nutFree => Icons.verified_outlined,
    };
  }
}
