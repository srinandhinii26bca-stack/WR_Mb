import 'package:material_ui/material_ui.dart';

import '../core/theme/app_spacing.dart';
import '../models/dietary_tag.dart';
import 'category_style.dart';

class DietaryFilterChip extends StatelessWidget {
  const DietaryFilterChip({
    super.key,
    required this.tag,
    required this.selected,
    required this.onSelected,
  });

  final DietaryTag tag;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return FilterChip(
      avatar: selected
          ? null
          : Icon(
              CategoryStyle.iconForDietaryTag(tag),
              size: 16,
              color: colorScheme.primary,
            ),
      label: Text(tag.label),
      selected: selected,
      onSelected: onSelected,
      visualDensity: VisualDensity.comfortable,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
    );
  }
}
