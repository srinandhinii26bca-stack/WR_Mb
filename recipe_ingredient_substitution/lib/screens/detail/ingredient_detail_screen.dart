import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/ingredient.dart';
import '../../providers/saved_provider.dart';
import '../../widgets/category_style.dart';
import '../../widgets/substitution_card.dart';

class IngredientDetailScreen extends StatelessWidget {
  const IngredientDetailScreen({super.key, required this.ingredient});

  final Ingredient ingredient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final savedProvider = context.watch<SavedProvider>();
    final isFavorite = savedProvider.isFavorite(ingredient.id);
    final style = CategoryStyle.forCategory(ingredient.category);

    return Scaffold(
      appBar: AppBar(
        title: Text(ingredient.name),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: IconButton(
              tooltip: isFavorite ? 'Remove bookmark' : 'Bookmark ingredient',
              icon: Icon(
                isFavorite
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: isFavorite ? colorScheme.secondary : null,
              ),
              onPressed: () {
                savedProvider.toggleFavorite(ingredient.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isFavorite
                          ? 'Removed from bookmarks'
                          : 'Saved ${ingredient.name} to bookmarks',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: style.color.withValues(
                            alpha: isDark ? 0.22 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: Icon(style.icon, color: style.color, size: 28),
                      ),
                      const SizedBox(width: AppSpacing.sm + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xxs,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs + 2,
                                    vertical: AppSpacing.xxs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: style.color.withValues(
                                      alpha: isDark ? 0.22 : 0.12,
                                    ),
                                    borderRadius: AppRadii.badgeRadius,
                                  ),
                                  child: Text(
                                    ingredient.category,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: style.color,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs + 2,
                                    vertical: AppSpacing.xxs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest,
                                    borderRadius: AppRadii.badgeRadius,
                                  ),
                                  child: Text(
                                    'Base: ${ingredient.defaultUnit}',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              ingredient.name,
                              style: theme.textTheme.headlineSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    ingredient.description,
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Text('Best Substitutions', style: theme.textTheme.titleLarge),
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs + 2,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: AppRadii.badgeRadius,
                ),
                child: Text(
                  '${ingredient.substitutions.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Tap any swap to save it to your recent lookups.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          for (final sub in ingredient.substitutions)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
              child: SubstitutionCard(
                substitution: sub,
                defaultUnit: ingredient.defaultUnit,
                isFavorite: savedProvider.isSubstitutionFavorite(
                  ingredient.id,
                  sub.id,
                ),
                onToggleFavorite: () async {
                  final added = await savedProvider.toggleFavoriteSubstitution(
                    ingredientId: ingredient.id,
                    substitutionId: sub.id,
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        added
                            ? 'Added "${sub.name}" to favourites.'
                            : 'Removed "${sub.name}" from favourites.',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                onTap: () {
                  savedProvider.recordView(
                    ingredientId: ingredient.id,
                    ingredientName: ingredient.name,
                    substitutionName: sub.name,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Logged "${sub.name}" to recent lookups.'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
