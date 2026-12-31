import 'package:material_ui/material_ui.dart';

import '../core/constants/app_categories.dart';
import '../core/theme/app_spacing.dart';
import 'category_style.dart';

/// Horizontal scrollable filter bar for filtering substitution cards and
/// ingredient guides by canonical ingredient category.
class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.md),
  });

  final String? selectedCategory;
  final ValueChanged<String?> onCategorySelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 44,
      child: ListView(
        padding: padding,
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: ChoiceChip(
              label: const Text('All Categories'),
              selected: selectedCategory == null,
              onSelected: (_) => onCategorySelected(null),
            ),
          ),
          for (final category in AppCategories.all)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: ChoiceChip(
                avatar: Icon(
                  CategoryStyle.forCategory(category).icon,
                  size: 16,
                  color: selectedCategory == category
                      ? colorScheme.onPrimaryContainer
                      : CategoryStyle.forCategory(category).color,
                ),
                label: Text(category),
                selected: selectedCategory == category,
                onSelected: (selected) =>
                    onCategorySelected(selected ? category : null),
              ),
            ),
        ],
      ),
    );
  }
}
