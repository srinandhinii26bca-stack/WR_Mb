import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/utils/ratio_formatter.dart';
import '../models/substitution_card_record.dart';
import 'category_label.dart';
import 'category_style.dart';
import 'favourite_icon_button.dart';

/// Unified rounded card combining an original ingredient, its substitute
/// ingredients, and personal cooking notes.
class StructuredSubstitutionCard extends StatelessWidget {
  const StructuredSubstitutionCard({
    super.key,
    required this.card,
    required this.onToggleFavorite,
    required this.onEdit,
    required this.onDelete,
    this.onTap,
  });

  final SubstitutionCardRecord card;
  final VoidCallback onToggleFavorite;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final style = CategoryStyle.forCategory(card.category);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Section 1: Original Ingredient
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Icon(style.icon, color: style.color, size: 24),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ORIGINAL INGREDIENT',
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        card.originalName,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xxs + 2),
                      Wrap(
                        spacing: AppSpacing.xs - 2,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          CategoryLabel.forCategory(card.category),
                          if (card.hasOriginalQuantity)
                            CategoryLabel(
                              label: card.originalQuantity!,
                              icon: Icons.scale_outlined,
                            ),
                          if (card.rating != null)
                            CategoryLabel(
                              label: '${card.rating}/5',
                              icon: Icons.star_rounded,
                              color: isDark
                                  ? const Color(0xFFF6D28B)
                                  : const Color(0xFF7D5308),
                              backgroundColor: AppColors.saffron.withValues(
                                alpha: isDark ? 0.28 : 0.18,
                              ),
                            ),
                          if (card.usageCount > 0)
                            CategoryLabel(
                              label: 'Used ${card.usageCount}×',
                              icon: Icons.trending_up_rounded,
                              color: colorScheme.onSecondaryContainer,
                              backgroundColor: colorScheme.secondaryContainer,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                FavouriteIconButton(
                  isFavourite: card.isFavorite,
                  onPressed: onToggleFavorite,
                ),
                PopupMenuButton<String>(
                  tooltip: 'Card actions',
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: AppSpacing.xs),
                          Text('Edit card'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded, size: 18),
                          SizedBox(width: AppSpacing.xs),
                          Text('Delete card'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(),

          // Section 2: Substitute Ingredients
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.swap_horiz_rounded,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.xxs + 2),
                    Flexible(
                      child: Text(
                        'SUBSTITUTE INGREDIENTS (${card.substitutes.length})',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          letterSpacing: 0.6,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                for (var i = 0; i < card.substitutes.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i == card.substitutes.length - 1
                          ? 0
                          : AppSpacing.xs,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer.withValues(
                          alpha: isDark ? 0.45 : 0.35,
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i + 1}.',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  card.substitutes[i].name,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xxs + 2),
                          Padding(
                            padding: const EdgeInsets.only(left: 18),
                            child: CategoryLabel(
                              label: card.substitutes[i].displayQuantity,
                              icon: Icons.scale_outlined,
                              color: colorScheme.onPrimaryContainer,
                              backgroundColor: colorScheme.surface.withValues(
                                alpha: isDark ? 0.3 : 0.75,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Section 3: Cooking Notes
          if (card.hasCookingNotes) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.edit_note_rounded,
                        size: 17,
                        color: colorScheme.secondary,
                      ),
                      const SizedBox(width: AppSpacing.xxs + 2),
                      Text(
                        'COOKING NOTES',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.secondary,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  if (card.experience.isNotEmpty)
                    _CardNoteRow(
                      label: 'Experience',
                      value: card.experience,
                    ),
                  if (card.preparationInstructions.isNotEmpty)
                    _CardNoteRow(
                      label: 'Preparation',
                      value: card.preparationInstructions,
                    ),
                  if (card.tasteDifference.isNotEmpty)
                    _CardNoteRow(
                      label: 'Taste',
                      value: card.tasteDifference,
                    ),
                  if (card.textureChanges.isNotEmpty)
                    _CardNoteRow(
                      label: 'Texture',
                      value: card.textureChanges,
                    ),
                  if (card.otherObservations.isNotEmpty)
                    _CardNoteRow(
                      label: 'Observations',
                      value: card.otherObservations,
                    ),
                ],
              ),
            ),
          ],

          // Footer: Dietary tags & timestamp
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs + 2,
            ),
            child: Row(
              children: [
                Expanded(
                  child: card.dietaryTags.isNotEmpty
                      ? Wrap(
                          spacing: AppSpacing.xs - 2,
                          runSpacing: AppSpacing.xxs,
                          children: [
                            for (final tag in card.dietaryTags.take(3))
                              CategoryLabel(label: tag.label),
                          ],
                        )
                      : Text(
                          card.hasCookingNotes
                              ? 'Saved substitution card'
                              : 'No cooking notes added',
                          style: theme.textTheme.labelSmall,
                        ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  RatioFormatter.formatTimestamp(card.updatedAt),
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _CardNoteRow extends StatelessWidget {
  const _CardNoteRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs + 2),
      child: RichText(
        text: TextSpan(
          style: theme.textTheme.bodyMedium,
          children: [
            TextSpan(
              text: '$label: ',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
