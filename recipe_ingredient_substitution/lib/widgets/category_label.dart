import 'package:material_ui/material_ui.dart';

import '../core/theme/app_spacing.dart';
import 'category_style.dart';

/// Reusable pill label for ingredient categories, dietary tags, and status badges.
class CategoryLabel extends StatelessWidget {
  const CategoryLabel({
    super.key,
    required this.label,
    this.color,
    this.backgroundColor,
    this.icon,
    this.showCategoryIcon = false,
  });

  /// Builds a tinted pill automatically styled for an ingredient category.
  factory CategoryLabel.forCategory(
    String category, {
    Key? key,
    bool showIcon = false,
  }) {
    final style = CategoryStyle.forCategory(category);
    return CategoryLabel(
      key: key,
      label: category,
      color: style.color,
      icon: showIcon ? style.icon : null,
      showCategoryIcon: showIcon,
    );
  }

  final String label;
  final Color? color;
  final Color? backgroundColor;
  final IconData? icon;
  final bool showCategoryIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final fg = color ?? colorScheme.onSurfaceVariant;
    final bg =
        backgroundColor ??
        (color != null
            ? color!.withValues(alpha: isDark ? 0.24 : 0.13)
            : colorScheme.surfaceContainerHighest);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs + 1,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadii.badgeRadius),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: fg),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
