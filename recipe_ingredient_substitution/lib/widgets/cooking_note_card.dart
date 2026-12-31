import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/utils/ratio_formatter.dart';
import '../models/cooking_note.dart';
import 'category_label.dart';

/// Rounded card displaying a user's personal cooking note and observations.
class CookingNoteCard extends StatelessWidget {
  const CookingNoteCard({
    super.key,
    required this.note,
    required this.onEdit,
    required this.onDelete,
  });

  final CookingNote note;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      clipBehavior: Clip.antiAlias,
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
                        note.ingredientName,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xxs + 2),
                      Wrap(
                        spacing: AppSpacing.xs - 2,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          if (note.substitutionName.isNotEmpty)
                            CategoryLabel(
                              label: 'Used: ${note.substitutionName}',
                              icon: Icons.swap_horiz_rounded,
                              color: colorScheme.onPrimaryContainer,
                              backgroundColor: colorScheme.primaryContainer,
                            ),
                          if (note.rating != null)
                            CategoryLabel(
                              label: '${note.rating}/5',
                              icon: Icons.star_rounded,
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
                IconButton(
                  tooltip: 'Edit note',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: 'Delete note',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: colorScheme.error,
                  ),
                  onPressed: onDelete,
                ),
              ],
            ),
            if (note.experience.isNotEmpty)
              _NoteDetailRow(
                icon: Icons.menu_book_outlined,
                label: 'Experience',
                value: note.experience,
                iconColor: colorScheme.primary,
              ),
            if (note.preparationInstructions.isNotEmpty)
              _NoteDetailRow(
                icon: Icons.format_list_numbered_rounded,
                label: 'Preparation',
                value: note.preparationInstructions,
                iconColor: AppColors.dairyTint,
              ),
            if (note.tasteDifference.isNotEmpty)
              _NoteDetailRow(
                icon: Icons.restaurant_outlined,
                label: 'Taste Difference',
                value: note.tasteDifference,
                iconColor: colorScheme.secondary,
              ),
            if (note.textureChanges.isNotEmpty)
              _NoteDetailRow(
                icon: Icons.grain_rounded,
                label: 'Texture Changes',
                value: note.textureChanges,
                iconColor: AppColors.grainTint,
              ),
            if (note.otherObservations.isNotEmpty)
              _NoteDetailRow(
                icon: Icons.lightbulb_outline_rounded,
                label: 'Observations',
                value: note.otherObservations,
                iconColor: colorScheme.tertiary,
              ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Updated ${RatioFormatter.formatTimestamp(note.updatedAt)}',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteDetailRow extends StatelessWidget {
  const _NoteDetailRow({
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
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelMedium),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
