import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/ratio_formatter.dart';
import '../../models/substitution_card_record.dart';
import '../../providers/saved_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/widgets.dart';

/// Full detail view for a saved [SubstitutionCardRecord], displaying the
/// original ingredient, available replacements and quantities, cooking notes,
/// and creation date.
class SubstitutionCardDetailScreen extends StatelessWidget {
  const SubstitutionCardDetailScreen({super.key, required this.initialCard});

  final SubstitutionCardRecord initialCard;

  Future<void> _confirmDelete(
    BuildContext context,
    SubstitutionCardRecord card,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete substitution card?'),
        content: Text(
          'This will permanently remove the saved card for ${card.originalName}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<SavedProvider>().deleteSubstitutionCard(card.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted card for ${card.originalName}.')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final savedProvider = context.watch<SavedProvider>();

    SubstitutionCardRecord card = initialCard;
    for (final item in savedProvider.substitutionCards) {
      if (item.id == initialCard.id) {
        card = item;
        break;
      }
    }

    final style = CategoryStyle.forCategory(card.category);
    final originalQtyText = card.hasOriginalQuantity
        ? card.originalQuantity!
        : 'As needed';
    final wasUpdated =
        card.updatedAt.difference(card.createdAt).inSeconds.abs() >= 60;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Substitution Details'),
        actions: [
          FavouriteIconButton(
            isFavourite: card.isFavorite,
            onPressed: () => savedProvider.toggleCardFavorite(card.id),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: IconButton(
              tooltip: 'Edit card',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(
                context,
              ).pushNamed(AppRoutes.saveSubstitutionCard, arguments: card),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          // Original Ingredient Header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: style.color.withValues(
                            alpha: isDark ? 0.22 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: Icon(style.icon, color: style.color, size: 30),
                      ),
                      const SizedBox(width: AppSpacing.sm + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ORIGINAL INGREDIENT',
                              style: theme.textTheme.labelSmall?.copyWith(
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              card.originalName,
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.xs - 2,
                              runSpacing: AppSpacing.xxs,
                              children: [
                                CategoryLabel.forCategory(
                                  card.category,
                                  showIcon: true,
                                ),
                                CategoryLabel(
                                  label: 'Qty: $originalQtyText',
                                  icon: Icons.scale_outlined,
                                ),
                                if (card.rating != null)
                                  CategoryLabel(
                                    label: '${card.rating} / 5',
                                    icon: Icons.star_rounded,
                                    color: isDark
                                        ? const Color(0xFFF6D28B)
                                        : const Color(0xFF7D5308),
                                    backgroundColor: AppColors.saffron
                                        .withValues(
                                          alpha: isDark ? 0.28 : 0.18,
                                        ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (card.dietaryTags.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.xs - 2,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        for (final tag in card.dietaryTags)
                          CategoryLabel(
                            label: tag.label,
                            icon: CategoryStyle.iconForDietaryTag(tag),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Creation & Update Metadata
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Created on ${RatioFormatter.formatFullDateTime(card.createdAt)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (wasUpdated) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Icon(
                          Icons.update_rounded,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Last updated ${RatioFormatter.formatFullDateTime(card.updatedAt)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Available Replacements & Quantities
          SectionHeader(
            title: 'Available Replacements',
            subtitle:
                'Compare each substitute option and replacement quantity.',
            count: card.substitutes.length,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < card.substitutes.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Card(
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CategoryLabel(
                            label: 'Option ${i + 1}',
                            color: colorScheme.onPrimaryContainer,
                            backgroundColor: colorScheme.primaryContainer,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              card.substitutes[i].name,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer.withValues(
                            alpha: isDark ? 0.5 : 0.4,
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
                                  originalQtyText,
                                  card.substitutes[i].displayQuantity,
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
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),

          // Cooking Notes Section
          const SectionHeader(
            title: 'Cooking Notes',
            subtitle: 'Personal observations saved with this card.',
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!card.hasCookingNotes)
            InfoSectionCard(
              title: 'No cooking notes yet',
              subtitle:
                  'Add preparation steps, taste differences, texture changes, or tips after trying a replacement.',
              icon: Icons.edit_note_rounded,
              child: AppButton(
                label: 'Add Cooking Notes',
                icon: Icons.edit_outlined,
                variant: AppButtonVariant.tonal,
                onPressed: () => Navigator.of(
                  context,
                ).pushNamed(AppRoutes.saveSubstitutionCard, arguments: card),
              ),
            )
          else
            InfoSectionCard(
              title: 'Recorded Observations',
              icon: Icons.edit_note_rounded,
              iconColor: colorScheme.secondary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (card.rating != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        children: [
                          for (var star = 1; star <= 5; star++)
                            Icon(
                              card.rating! >= star
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 20,
                              color: card.rating! >= star
                                  ? AppColors.saffron
                                  : colorScheme.outline,
                            ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${card.rating} out of 5',
                            style: theme.textTheme.labelMedium,
                          ),
                        ],
                      ),
                    ),
                  if (card.experience.isNotEmpty)
                    _DetailNoteBlock(
                      icon: Icons.menu_book_outlined,
                      label: 'Personal Experience',
                      value: card.experience,
                      iconColor: colorScheme.primary,
                    ),
                  if (card.preparationInstructions.isNotEmpty)
                    _DetailNoteBlock(
                      icon: Icons.format_list_numbered_rounded,
                      label: 'Preparation Instructions',
                      value: card.preparationInstructions,
                      iconColor: AppColors.dairyTint,
                    ),
                  if (card.tasteDifference.isNotEmpty)
                    _DetailNoteBlock(
                      icon: Icons.restaurant_outlined,
                      label: 'Taste Differences',
                      value: card.tasteDifference,
                      iconColor: colorScheme.secondary,
                    ),
                  if (card.textureChanges.isNotEmpty)
                    _DetailNoteBlock(
                      icon: Icons.grain_rounded,
                      label: 'Texture Changes',
                      value: card.textureChanges,
                      iconColor: AppColors.grainTint,
                    ),
                  if (card.otherObservations.isNotEmpty)
                    _DetailNoteBlock(
                      icon: Icons.lightbulb_outline_rounded,
                      label: 'Other Observations',
                      value: card.otherObservations,
                      iconColor: colorScheme.tertiary,
                    ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border(
              top: BorderSide(color: colorScheme.outlineVariant, width: 1),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Delete',
                    icon: Icons.delete_outline_rounded,
                    variant: AppButtonVariant.outlined,
                    onPressed: () => _confirmDelete(context, card),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: AppButton(
                    label: 'Edit Card',
                    icon: Icons.edit_outlined,
                    onPressed: () => Navigator.of(context).pushNamed(
                      AppRoutes.saveSubstitutionCard,
                      arguments: card,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailNoteBlock extends StatelessWidget {
  const _DetailNoteBlock({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelMedium),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
