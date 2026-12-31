import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_categories.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/dietary_tag.dart';
import '../../models/reverse_substitute_match.dart';
import '../../models/substitution_card_record.dart';
import '../../providers/saved_provider.dart';
import '../../providers/substitution_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/widgets.dart';

enum _MySubsTab { all, cards, custom }

class MySubstitutionsScreen extends StatefulWidget {
  const MySubstitutionsScreen({super.key});

  @override
  State<MySubstitutionsScreen> createState() => _MySubstitutionsScreenState();
}

class _MySubstitutionsScreenState extends State<MySubstitutionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  _MySubsTab _activeTab = _MySubsTab.all;
  IngredientSearchMode _searchMode = IngredientSearchMode.byOriginal;
  CardSortOption _sortOption = CardSortOption.recentlyAdded;
  bool _favouritesOnly = false;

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
    final selectedCategory = substitutionProvider.selectedCategory;
    final filteredIngredients = substitutionProvider.filteredIngredients;
    final customItems = savedProvider.customSubstitutions.where((item) {
      if (selectedCategory != null &&
          AppCategories.normalize(item.category) != selectedCategory) {
        return false;
      }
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
    final savedCards = savedProvider.searchSubstitutionCards(
      query,
      dietaryFilters: substitutionProvider.activeFilters,
      categoryFilter: selectedCategory,
      favouritesOnly: _favouritesOnly,
      sortBy: _sortOption,
    );
    final isBySubstitute = _searchMode == IngredientSearchMode.bySubstitute;
    final reverseCardMatches = isBySubstitute
        ? savedProvider.searchCardsBySubstitute(
            query,
            dietaryFilters: substitutionProvider.activeFilters,
            categoryFilter: selectedCategory,
          )
        : const [];
    final reverseGuideMatches = isBySubstitute
        ? substitutionProvider.searchGuidesBySubstitute(
            query,
            dietaryFilters: substitutionProvider.activeFilters,
            categoryFilter: selectedCategory,
          )
        : const [];

    final hasFilters =
        query.isNotEmpty ||
        selectedCategory != null ||
        _favouritesOnly ||
        substitutionProvider.activeFilters.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.mySubstitutionsTitle),
        actions: [
          IconButton(
            tooltip: 'Add Original Ingredient',
            icon: const Icon(Icons.playlist_add_rounded),
            onPressed: () => Navigator.of(
              context,
            ).pushNamed(AppRoutes.addOriginalIngredient),
          ),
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
                    label: Text(
                      'All (${filteredIngredients.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment(
                    value: _MySubsTab.cards,
                    label: Text(
                      'Cards (${savedProvider.substitutionCards.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment(
                    value: _MySubsTab.custom,
                    label: Text(
                      'My Custom (${savedProvider.customSubstitutions.length})',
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
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: AppSearchBar(
              controller: _searchController,
              hintText: isBySubstitute
                  ? 'Search a substitute (e.g., yogurt, oat milk)'
                  : AppStrings.searchHint,
              onChanged: substitutionProvider.updateSearchQuery,
              onClear: () => substitutionProvider.updateSearchQuery(''),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<IngredientSearchMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: IngredientSearchMode.byOriginal,
                    icon: Icon(Icons.kitchen_outlined, size: 16),
                    label: Text('By Original'),
                  ),
                  ButtonSegment(
                    value: IngredientSearchMode.bySubstitute,
                    icon: Icon(Icons.swap_horiz_rounded, size: 16),
                    label: Text('By Substitute'),
                  ),
                ],
                selected: {_searchMode},
                onSelectionChanged: (selection) =>
                    setState(() => _searchMode = selection.first),
              ),
            ),
          ),
          CategoryFilterBar(
            selectedCategory: selectedCategory,
            onCategorySelected: substitutionProvider.setCategory,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              0,
            ),
            child: Row(
              children: [
                FilterChip(
                  avatar: Icon(
                    _favouritesOnly
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 16,
                    color: _favouritesOnly
                        ? theme.colorScheme.secondary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  label: const Text('Favourites'),
                  selected: _favouritesOnly,
                  visualDensity: VisualDensity.compact,
                  onSelected: (selected) =>
                      setState(() => _favouritesOnly = selected),
                ),
                const SizedBox(width: AppSpacing.xs),
                PopupMenuButton<CardSortOption>(
                  tooltip: 'Sort substitution cards',
                  initialValue: _sortOption,
                  onSelected: (option) => setState(() => _sortOption = option),
                  itemBuilder: (_) => [
                    for (final option in CardSortOption.values)
                      PopupMenuItem(
                        value: option,
                        child: Row(
                          children: [
                            Icon(
                              option == _sortOption
                                  ? Icons.check_rounded
                                  : Icons.sort_rounded,
                              size: 18,
                              color: option == _sortOption
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(option.label),
                          ],
                        ),
                      ),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.sort_rounded, size: 16),
                    label: Text(_sortOption.label),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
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
                      setState(() => _favouritesOnly = false);
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Reset filters'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: isBySubstitute
                ? (reverseCardMatches.isEmpty && reverseGuideMatches.isEmpty)
                      ? EmptyStateView(
                          icon: Icons.search_off_rounded,
                          title: 'No original ingredients found',
                          subtitle: hasFilters
                              ? 'Try another substitute name or clear dietary filters.'
                              : 'Add a substitution card to discover reverse matches.',
                          actionLabel: hasFilters
                              ? 'Clear Filters'
                              : 'Save Substitution Card',
                          onAction: hasFilters
                              ? () {
                                  _searchController.clear();
                                  substitutionProvider.clearFilters();
                                }
                              : () => Navigator.of(
                                  context,
                                ).pushNamed(AppRoutes.saveSubstitutionCard),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            AppSpacing.xl,
                          ),
                          children: [
                            if (reverseCardMatches.isNotEmpty) ...[
                              SectionHeader(
                                title: 'Saved Cards',
                                count: reverseCardMatches.length,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              for (final match in reverseCardMatches)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm,
                                  ),
                                  child: ReverseMatchCard(
                                    substituteName: match.substitute.name,
                                    replacesIngredientName:
                                        match.card.originalName,
                                    category: match.card.category,
                                    originalQuantity:
                                        match.card.hasOriginalQuantity
                                        ? match.card.originalQuantity!
                                        : 'As needed',
                                    replacementQuantity:
                                        match.substitute.displayQuantity,
                                    badgeText: 'Saved Card',
                                    onTap: () => Navigator.of(context)
                                        .pushNamed(
                                          AppRoutes.substitutionCardDetail,
                                          arguments: match.card,
                                        ),
                                  ),
                                ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            if (reverseGuideMatches.isNotEmpty) ...[
                              SectionHeader(
                                title: 'Ingredient Guides',
                                count: reverseGuideMatches.length,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              for (final match in reverseGuideMatches)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm,
                                  ),
                                  child: ReverseMatchCard(
                                    substituteName: match.substitution.name,
                                    replacesIngredientName:
                                        match.ingredient.name,
                                    category: match.ingredient.category,
                                    originalQuantity:
                                        match.ingredient.defaultUnit,
                                    replacementQuantity:
                                        match.substitution.ratio,
                                    onTap: () => Navigator.of(context)
                                        .pushNamed(
                                          AppRoutes.ingredientDetail,
                                          arguments: match.ingredient,
                                        ),
                                  ),
                                ),
                            ],
                          ],
                        )
                : switch (_activeTab) {
              _MySubsTab.all =>
                (filteredIngredients.isEmpty && savedCards.isEmpty)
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
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          AppSpacing.xl,
                        ),
                        children: [
                          if (hasFilters && savedCards.isNotEmpty) ...[
                            SectionHeader(
                              title: 'Matching Saved Cards',
                              count: savedCards.length,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (final card in savedCards)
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
                                      toggleCardFavouriteWithFeedback(
                                        context,
                                        card,
                                      ),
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
                            if (filteredIngredients.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              SectionHeader(
                                title: 'Ingredient Guides',
                                count: filteredIngredients.length,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                            ],
                          ],
                          for (final ingredient in filteredIngredients)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: IngredientCard(
                                ingredient: ingredient,
                                isFavorite: savedProvider.isFavorite(
                                  ingredient.id,
                                ),
                                onTap: () => Navigator.of(context).pushNamed(
                                  AppRoutes.ingredientDetail,
                                  arguments: ingredient,
                                ),
                              ),
                            ),
                        ],
                      ),
              _MySubsTab.cards =>
                savedCards.isEmpty
                    ? EmptyStateView(
                        icon: Icons.style_outlined,
                        title: hasFilters
                            ? 'No matching substitution cards'
                            : 'No substitution cards yet',
                        subtitle: hasFilters
                            ? 'Try removing filters to see all your saved cards.'
                            : 'Combine an original ingredient, substitutes, and cooking notes into one structured card.',
                        actionLabel: hasFilters
                            ? 'Clear Filters'
                            : 'Save Substitution Card',
                        onAction: hasFilters
                            ? () {
                                _searchController.clear();
                                substitutionProvider.clearFilters();
                              }
                            : () => Navigator.of(
                                context,
                              ).pushNamed(AppRoutes.saveSubstitutionCard),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          AppSpacing.xl,
                        ),
                        itemCount: savedCards.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final card = savedCards[index];
                          return StructuredSubstitutionCard(
                            card: card,
                            onTap: () => Navigator.of(context).pushNamed(
                              AppRoutes.substitutionCardDetail,
                              arguments: card,
                            ),
                            onToggleFavorite: () =>
                                toggleCardFavouriteWithFeedback(context, card),
                            onEdit: () => Navigator.of(context).pushNamed(
                              AppRoutes.saveSubstitutionCard,
                              arguments: card,
                            ),
                            onDelete: () =>
                                confirmAndDeleteSubstitutionCard(context, card),
                          );
                        },
                      ),
              _MySubsTab.custom =>
                customItems.isEmpty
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
