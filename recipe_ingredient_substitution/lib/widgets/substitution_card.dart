import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/utils/ratio_formatter.dart';
import '../models/substitution.dart';
import 'category_label.dart';
import 'favourite_icon_button.dart';

class SubstitutionCard extends StatelessWidget {
  const SubstitutionCard({
    super.key,
    required this.substitution,
    required this.defaultUnit,
    required this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
  });

  final Substitution substitution;
  final String defaultUnit;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isHigh = substitution.confidence.toLowerCase() == 'high';

    final badgeBg = isHigh
        ? (isDark
              ? AppColors.confidenceHighBgDark
              : AppColors.confidenceHighBgLight)
        : (isDark
              ? AppColors.confidenceMedBgDark
              : AppColors.confidenceMedBgLight);
    final badgeFg = isHigh
        ? (isDark
              ? AppColors.confidenceHighFgDark
              : AppColors.confidenceHighFgLight)
        : (isDark
              ? AppColors.confidenceMedFgDark
              : AppColors.confidenceMedFgLight);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          substitution.name,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xxs + 2),
                        Wrap(
                          spacing: AppSpacing.xs - 2,
                          runSpacing: AppSpacing.xxs,
                          children: [
                            CategoryLabel(
                              label: '${substitution.confidence} Match',
                              icon: isHigh
                                  ? Icons.verified_rounded
                                  : Icons.tips_and_updates_outlined,
                              color: badgeFg,
                              backgroundColor: badgeBg,
                            ),
                            if (substitution.isCustom)
                              CategoryLabel(
                                label: 'Custom',
                                color: isDark
                                    ? const Color(0xFFF6D28B)
                                    : const Color(0xFF7D5308),
                                backgroundColor: AppColors.saffron.withValues(
                                  alpha: isDark ? 0.28 : 0.18,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (onToggleFavorite != null)
                    FavouriteIconButton(
                      isFavourite: isFavorite,
                      onPressed: onToggleFavorite!,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(
                    alpha: isDark ? 0.55 : 0.45,
                  ),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.scale_outlined,
                      size: 18,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        RatioFormatter.summarizeUnit(
                          defaultUnit,
                          substitution.ratio,
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.local_dining_outlined,
                    size: 16,
                    color: colorScheme.secondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Best for: ${substitution.bestFor}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              if (substitution.notes.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      size: 16,
                      color: colorScheme.tertiary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        substitution.notes,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
              if (substitution.dietaryTags.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs - 2,
                  runSpacing: AppSpacing.xs - 2,
                  children: [
                    for (final tag in substitution.dietaryTags)
                      CategoryLabel(label: tag.label),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
