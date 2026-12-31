import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/ratio_formatter.dart';
import '../../providers/saved_provider.dart';
import '../../providers/substitution_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/widgets.dart';
import '../notes/add_cooking_note_screen.dart';

enum _SavedTab { favourites, notes, history }

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  _SavedTab _activeTab = _SavedTab.favourites;

  void _openAddNote() {
    Navigator.of(context).pushNamed(AppRoutes.addCookingNote);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final savedProvider = context.watch<SavedProvider>();
    final substitutionProvider = context.watch<SubstitutionProvider>();

    final favoriteSubs = substitutionProvider.resolveSubstitutionsByKeys(
      savedProvider.favoriteSubstitutionKeys,
    );
    final favoriteIngredients = savedProvider.favoriteIds
        .map(substitutionProvider.findById)
        .where((item) => item != null)
        .toList();
    final favoriteCards = savedProvider.substitutionCards
        .where((card) => card.isFavorite)
        .toList();
    final notes = savedProvider.cookingNotes;
    final history = savedProvider.history;
    final totalSaved =
        favoriteSubs.length +
        favoriteIngredients.length +
        favoriteCards.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.favouritesTitle),
        actions: [
          if (_activeTab == _SavedTab.notes)
            IconButton(
              tooltip: 'Add Cooking Note',
              icon: const Icon(Icons.note_add_outlined),
              onPressed: _openAddNote,
            ),
          if (_activeTab == _SavedTab.history && history.isNotEmpty)
            TextButton(
              onPressed: savedProvider.clearHistory,
              child: const Text('Clear'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_SavedTab>(
                segments: [
                  ButtonSegment(
                    value: _SavedTab.favourites,
                    label: Text(
                      'Favourites ($totalSaved)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment(
                    value: _SavedTab.notes,
                    label: Text(
                      'Notes (${notes.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment(
                    value: _SavedTab.history,
                    label: Text(
                      'Recent (${history.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                selected: {_activeTab},
                onSelectionChanged: (selection) =>
                    setState(() => _activeTab = selection.first),
              ),
            ),
          ),
          Expanded(
            child: switch (_activeTab) {
              _SavedTab.favourites =>
                totalSaved == 0
                    ? const EmptyStateView(
                        icon: Icons.favorite_border_rounded,
                        title: AppStrings.emptySavedTitle,
                        subtitle: AppStrings.emptySavedSubtitle,
                      )
                    : ListView(
                        padding: AppSpacing.screenPadding,
                        children: [
                          if (favoriteCards.isNotEmpty) ...[
                            Text(
                              'Favourite Substitution Cards',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (final card in favoriteCards)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: StructuredSubstitutionCard(
                                  card: card,
                                  onTap: () => Navigator.of(context).pushNamed(
                                    AppRoutes.substitutionCardDetail,
                                    arguments: card,
                                  ),
                                  onToggleFavorite: () =>
                                      savedProvider.toggleCardFavorite(card.id),
                                  onEdit: () => Navigator.of(context).pushNamed(
                                    AppRoutes.saveSubstitutionCard,
                                    arguments: card,
                                  ),
                                  onDelete: () =>
                                      confirmAndDeleteSubstitutionCard(
                                        context,
                                        card,
                                      ),
                                ),
                              ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (favoriteSubs.isNotEmpty) ...[
                            Text(
                              'Favourite Substitutions',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (final item in favoriteSubs)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: CompactSubstitutionTile(
                                  item: item,
                                  isFavorite: true,
                                  badgeText: item.substitution.isCustom
                                      ? 'Custom'
                                      : null,
                                  onToggleFavorite: () => savedProvider
                                      .toggleFavoriteSubstitution(
                                        ingredientId: item.ingredientId,
                                        substitutionId: item.substitution.id,
                                      ),
                                  onTap: () {
                                    final ingredient = substitutionProvider
                                        .findById(item.ingredientId);
                                    if (ingredient != null) {
                                      Navigator.of(context).pushNamed(
                                        AppRoutes.ingredientDetail,
                                        arguments: ingredient,
                                      );
                                    }
                                  },
                                ),
                              ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (favoriteIngredients.isNotEmpty) ...[
                            Text(
                              'Bookmarked Ingredients',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (final ingredient in favoriteIngredients)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: IngredientCard(
                                  ingredient: ingredient!,
                                  isFavorite: true,
                                  onTap: () => Navigator.of(context).pushNamed(
                                    AppRoutes.ingredientDetail,
                                    arguments: ingredient,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
              _SavedTab.notes =>
                notes.isEmpty
                    ? EmptyStateView(
                        icon: Icons.edit_note_rounded,
                        title: 'No cooking notes yet',
                        subtitle:
                            'Log personal experiences, prep tips, taste differences, and texture changes.',
                        actionLabel: 'Add Cooking Note',
                        onAction: _openAddNote,
                      )
                    : ListView.separated(
                        padding: AppSpacing.screenPadding,
                        itemCount: notes.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final note = notes[index];
                          return CookingNoteCard(
                            note: note,
                            onEdit: () => Navigator.of(context).pushNamed(
                              AppRoutes.addCookingNote,
                              arguments: CookingNoteRouteArgs(
                                existingNote: note,
                              ),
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
                          );
                        },
                      ),
              _SavedTab.history =>
                history.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.history_rounded,
                        title: 'No recent lookups',
                        subtitle:
                            'Tap any substitution inside an ingredient guide to keep it handy here.',
                      )
                    : ListView.separated(
                        padding: AppSpacing.screenPadding,
                        itemCount: history.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final entry = history[index];
                          final ingredient = substitutionProvider.findById(
                            entry.ingredientId,
                          );

                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.xs,
                              ),
                              leading: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.md,
                                  ),
                                ),
                                child: Icon(
                                  Icons.swap_horiz_rounded,
                                  color: theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                              title: Text(
                                entry.ingredientName,
                                style: theme.textTheme.titleSmall,
                              ),
                              subtitle: Text(
                                '${entry.substitutionName}\n${RatioFormatter.formatTimestamp(entry.viewedAt)}',
                                style: theme.textTheme.bodySmall,
                              ),
                              isThreeLine: true,
                              trailing: ingredient != null
                                  ? const Icon(Icons.chevron_right_rounded)
                                  : null,
                              onTap: ingredient == null
                                  ? null
                                  : () => Navigator.of(context).pushNamed(
                                      AppRoutes.ingredientDetail,
                                      arguments: ingredient,
                                    ),
                            ),
                          );
                        },
                      ),
            },
          ),
        ],
      ),
    );
  }
}
