import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/dietary_tag.dart';
import '../../providers/saved_provider.dart';
import '../../providers/substitution_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/compact_substitution_tile.dart';
import '../../widgets/dietary_filter_chip.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/ingredient_card.dart';

enum _MySubsTab { all, custom }

class MySubstitutionsScreen extends StatefulWidget {
  const MySubstitutionsScreen({super.key});

  @override
  State<MySubstitutionsScreen> createState() => _MySubstitutionsScreenState();
}

class _MySubstitutionsScreenState extends State<MySubstitutionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  _MySubsTab _activeTab = _MySubsTab.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openAddSubstitution() {
    Navigator.of(context).pushNamed(AppRoutes.addSubstitution);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final substitutionProvider = context.watch<SubstitutionProvider>();
    final savedProvider = context.watch<SavedProvider>();

    if (_searchController.text != substitutionProvider.searchQuery) {
      _searchController.value = TextEditingValue(
        text: substitutionProvider.searchQuery,
        selection: TextSelection.collapsed(
          offset: substitutionProvider.searchQuery.length,
        ),
      );
    }

    final query = substitutionProvider.searchQuery.trim().toLowerCase();
    final filteredIngredients = substitutionProvider.filteredIngredients;
    final customItems = savedProvider.customSubstitutions.where((item) {
      final matchesQuery =
          query.isEmpty ||
          item.ingredientName.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.substitution.name.toLowerCase().contains(query);
      if (!matchesQuery) return false;
      if (substitutionProvider.activeFilters.isEmpty) return true;
      return substitutionProvider.activeFilters.every(
        item.substitution.dietaryTags.contains,
      );
    }).toList();

    final hasFilters =
        query.isNotEmpty || substitutionProvider.activeFilters.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.mySubstitutionsTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: IconButton(
              tooltip: 'Add Substitution',
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: _openAddSubstitution,
            ),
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
              child: SegmentedButton<_MySubsTab>(
                segments: [
                  ButtonSegment(
                    value: _MySubsTab.all,
                    icon: const Icon(Icons.kitchen_outlined, size: 18),
                    label: Text('All (${filteredIngredients.length})'),
                  ),
                  ButtonSegment(
                    value: _MySubsTab.custom,
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: Text(
                      'My Custom (${savedProvider.customSubstitutions.length})',
                    ),
                  ),
                ],
                selected: {_activeTab},
                onSelectionChanged: (selection) =>
                    setState(() => _activeTab = selection.first),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: AppStrings.searchHint,
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: theme.colorScheme.primary,
                ),
                suffixIcon: substitutionProvider.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          substitutionProvider.updateSearchQuery('');
                        },
                      )
                    : null,
              ),
              onChanged: substitutionProvider.updateSearchQuery,
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              scrollDirection: Axis.horizontal,
              itemCount: DietaryTag.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (_, index) {
                final tag = DietaryTag.values[index];
                return DietaryFilterChip(
                  tag: tag,
                  selected: substitutionProvider.activeFilters.contains(tag),
                  onSelected: (_) => substitutionProvider.toggleFilter(tag),
                );
              },
            ),
          ),
          if (hasFilters)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      substitutionProvider.clearFilters();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Reset filters'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: _activeTab == _MySubsTab.all
                ? filteredIngredients.isEmpty
                      ? EmptyStateView(
                          icon: Icons.search_off_rounded,
                          title: 'No matching ingredients',
                          subtitle:
                              'Try another keyword, clear filters, or add a custom substitution.',
                          actionLabel: hasFilters
                              ? 'Clear Filters'
                              : 'Add Substitution',
                          onAction: hasFilters
                              ? () {
                                  _searchController.clear();
                                  substitutionProvider.clearFilters();
                                }
                              : _openAddSubstitution,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            AppSpacing.xl,
                          ),
                          itemCount: filteredIngredients.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final ingredient = filteredIngredients[index];
                            return IngredientCard(
                              ingredient: ingredient,
                              isFavorite: savedProvider.isFavorite(
                                ingredient.id,
                              ),
                              onTap: () => Navigator.of(context).pushNamed(
                                AppRoutes.ingredientDetail,
                                arguments: ingredient,
                              ),
                            );
                          },
                        )
                : customItems.isEmpty
                ? EmptyStateView(
                    icon: Icons.add_circle_outline_rounded,
                    title: hasFilters
                        ? 'No matching custom substitutions'
                        : 'No custom substitutions yet',
                    subtitle: hasFilters
                        ? 'Try removing filters to see all your saved custom swaps.'
                        : 'Create your own kitchen swaps and keep them organized offline.',
                    actionLabel: hasFilters
                        ? 'Clear Filters'
                        : 'Add Substitution',
                    onAction: hasFilters
                        ? () {
                            _searchController.clear();
                            substitutionProvider.clearFilters();
                          }
                        : _openAddSubstitution,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.xs,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    itemCount: customItems.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final item = customItems[index];
                      return Dismissible(
                        key: ValueKey(item.compositeKey),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: AppRadii.cardRadius,
                          ),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                        onDismissed: (_) {
                          savedProvider.removeCustomSubstitution(
                            item.compositeKey,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Removed "${item.substitution.name}".',
                              ),
                            ),
                          );
                        },
                        child: CompactSubstitutionTile(
                          item: item,
                          badgeText: 'Custom',
                          isFavorite: savedProvider.isSubstitutionFavorite(
                            item.ingredientId,
                            item.substitution.id,
                          ),
                          onToggleFavorite: () =>
                              savedProvider.toggleFavoriteSubstitution(
                                ingredientId: item.ingredientId,
                                substitutionId: item.substitution.id,
                              ),
                          onTap: () {
                            final ingredient = substitutionProvider.findById(
                              item.ingredientId,
                            );
                            if (ingredient != null) {
                              Navigator.of(context).pushNamed(
                                AppRoutes.ingredientDetail,
                                arguments: ingredient,
                              );
                            }
                          },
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
