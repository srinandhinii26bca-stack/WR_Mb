import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../models/dietary_tag.dart';

class CategoryStyle {
  const CategoryStyle({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  static CategoryStyle forCategory(String category) {
    return switch (category.toLowerCase()) {
      'dairy' => const CategoryStyle(
        icon: Icons.water_drop_outlined,
        color: AppColors.dairyTint,
      ),
      'baking' => const CategoryStyle(
        icon: Icons.bakery_dining_outlined,
        color: AppColors.bakingTint,
      ),
      'grains & flour' || 'grains' || 'flour' => const CategoryStyle(
        icon: Icons.grain,
        color: AppColors.grainTint,
      ),
      'fats & oils' || 'oils' || 'fats' => const CategoryStyle(
        icon: Icons.opacity,
        color: AppColors.oilTint,
      ),
      _ => const CategoryStyle(
        icon: Icons.restaurant_outlined,
        color: AppColors.herbGreen,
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
