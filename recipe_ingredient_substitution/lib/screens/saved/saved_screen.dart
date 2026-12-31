import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/ratio_formatter.dart';
import '../../providers/saved_provider.dart';
import '../../providers/substitution_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/compact_substitution_tile.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/ingredient_card.dart';

enum _SavedTab { favourites, history }

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  _SavedTab _activeTab = _SavedTab.favourites;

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
    final history = savedProvider.history;
    final totalSaved = favoriteSubs.length + favoriteIngredients.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.favouritesTitle),
        actions: [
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
                    icon: const Icon(Icons.favorite_outline_rounded, size: 18),
                    label: Text('Favourites ($totalSaved)'),
                  ),
                  ButtonSegment(
                    value: _SavedTab.history,
                    icon: const Icon(Icons.history_rounded, size: 18),
                    label: Text('Recent (${history.length})'),
                  ),
                ],
                selected: {_activeTab},
                onSelectionChanged: (selection) =>
                    setState(() => _activeTab = selection.first),
              ),
            ),
          ),
          Expanded(
            child: _activeTab == _SavedTab.favourites
                ? totalSaved == 0
                      ? const EmptyStateView(
                          icon: Icons.favorite_border_rounded,
                          title: AppStrings.emptySavedTitle,
                          subtitle: AppStrings.emptySavedSubtitle,
                        )
                      : ListView(
                          padding: AppSpacing.screenPadding,
                          children: [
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
                                    onTap: () => Navigator.of(context)
                                        .pushNamed(
                                          AppRoutes.ingredientDetail,
                                          arguments: ingredient,
                                        ),
                                  ),
                                ),
                            ],
                          ],
                        )
                : history.isEmpty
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
                              borderRadius: BorderRadius.circular(AppRadii.md),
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
          ),
        ],
      ),
    );
  }
}
