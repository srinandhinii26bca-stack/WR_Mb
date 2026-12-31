import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/ingredient.dart';
import '../../providers/saved_provider.dart';
import '../../providers/substitution_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/widgets.dart';
import '../notes/add_cooking_note_screen.dart';

class IngredientDetailScreen extends StatelessWidget {
  const IngredientDetailScreen({super.key, required this.ingredient});

  final Ingredient ingredient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final savedProvider = context.watch<SavedProvider>();
    final liveIngredient =
        context.watch<SubstitutionProvider>().findById(ingredient.id) ??
        ingredient;
    final isFavorite = savedProvider.isFavorite(liveIngredient.id);
    final style = CategoryStyle.forCategory(liveIngredient.category);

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
                                CategoryLabel.forCategory(
                                  ingredient.category,
                                  showIcon: true,
                                ),
                                CategoryLabel(
                                  label: 'Base: ${ingredient.defaultUnit}',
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
          SectionHeader(
            title: 'Best Substitutions',
            subtitle: 'Tap any swap to save it to your recent lookups.',
            count: liveIngredient.substitutions.length,
            actionLabel: 'Add swap',
            onAction: () => Navigator.of(
              context,
            ).pushNamed(AppRoutes.addSubstitution, arguments: liveIngredient),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          for (final sub in liveIngredient.substitutions)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
              child: SubstitutionCard(
                substitution: sub,
                defaultUnit: liveIngredient.defaultUnit,
                isFavorite: savedProvider.isSubstitutionFavorite(
                  liveIngredient.id,
                  sub.id,
                ),
                onToggleFavorite: () async {
                  final added = await savedProvider.toggleFavoriteSubstitution(
                    ingredientId: liveIngredient.id,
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
                    ingredientId: liveIngredient.id,
                    ingredientName: liveIngredient.name,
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
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(
            title: 'Cooking Notes',
            subtitle:
                'Record your experience, taste, texture, and prep observations.',
            count: savedProvider
                .notesForIngredient(liveIngredient.id, liveIngredient.name)
                .length,
            actionLabel: 'Add note',
            onAction: () => Navigator.of(context).pushNamed(
              AppRoutes.addCookingNote,
              arguments: CookingNoteRouteArgs(
                ingredientId: liveIngredient.id,
                ingredientName: liveIngredient.name,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Builder(
            builder: (context) {
              final notes = savedProvider.notesForIngredient(
                liveIngredient.id,
                liveIngredient.name,
              );
              if (notes.isEmpty) {
                return Card(
                  child: Padding(
                    padding: AppSpacing.cardPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No cooking notes yet for ${liveIngredient.name}',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Save prep steps, taste differences, texture changes, or tips after trying a swap.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: 'Add Cooking Note',
                          icon: Icons.edit_note_rounded,
                          variant: AppButtonVariant.tonal,
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.addCookingNote,
                            arguments: CookingNoteRouteArgs(
                              ingredientId: liveIngredient.id,
                              ingredientName: liveIngredient.name,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final note in notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: CookingNoteCard(
                        note: note,
                        onEdit: () => Navigator.of(context).pushNamed(
                          AppRoutes.addCookingNote,
                          arguments: CookingNoteRouteArgs(existingNote: note),
                        ),
                        onDelete: () async {
                          await savedProvider.deleteCookingNote(note.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Cooking note deleted.'),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
