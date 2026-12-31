import 'package:material_ui/material_ui.dart';

import '../core/theme/app_spacing.dart';
import '../core/utils/ratio_formatter.dart';
import 'category_label.dart';
import 'category_style.dart';

/// Displays a reverse-search result clearly showing which original ingredient
/// a searched substitute ingredient can replace.
class ReverseMatchCard extends StatelessWidget {
  const ReverseMatchCard({
    super.key,
    required this.substituteName,
    required this.replacesIngredientName,
    required this.category,
    required this.originalQuantity,
    required this.replacementQuantity,
    required this.onTap,
    this.badgeText,
  });

  final String substituteName;
  final String replacesIngredientName;
  final String category;
  final String originalQuantity;
  final String replacementQuantity;
  final VoidCallback onTap;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final style = CategoryStyle.forCategory(category);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: style.color.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Icon(style.icon, color: style.color, size: 22),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs - 2,
                      runSpacing: AppSpacing.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          substituteName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                        if (badgeText != null)
                          CategoryLabel(
                            label: badgeText!,
                            color: colorScheme.onPrimaryContainer,
                            backgroundColor: colorScheme.primaryContainer,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs + 2),
                    Row(
                      children: [
                        Icon(
                          Icons.subdirectory_arrow_right_rounded,
                          size: 16,
                          color: colorScheme.secondary,
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: theme.textTheme.bodyMedium,
                              children: [
                                const TextSpan(text: 'Replaces '),
                                TextSpan(
                                  text: replacesIngredientName,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs - 2,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        CategoryLabel.forCategory(category),
                        CategoryLabel(
                          label: RatioFormatter.summarizeUnit(
                            originalQuantity,
                            replacementQuantity,
                          ),
                          icon: Icons.scale_outlined,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
