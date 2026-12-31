import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/reverse_substitute_match.dart';
import '../../providers/saved_provider.dart';
import '../../providers/substitution_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/widgets.dart';
import '../notes/add_cooking_note_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenSearch});

  final VoidCallback onOpenSearch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _liveQuery = '';
  IngredientSearchMode _searchMode = IngredientSearchMode.byOriginal;
  String? _selectedCardCategory;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() => _liveQuery = value);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _liveQuery = '');
  }

  void _submitSearch(String value) {
    context.read<SubstitutionProvider>().updateSearchQuery(value.trim());
    widget.onOpenSearch();
  }

  void _openAddSubstitution() {
    Navigator.of(context).pushNamed(AppRoutes.addSubstitution);
  }

  void _openAddOriginalIngredient() {
    Navigator.of(context).pushNamed(AppRoutes.addOriginalIngredient);
  }

  void _openAddCookingNote() {
    Navigator.of(context).pushNamed(AppRoutes.addCookingNote);
  }

  void _openSaveSubstitutionCard() {
    Navigator.of(context).pushNamed(AppRoutes.saveSubstitutionCard);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final substitutionProvider = context.watch<SubstitutionProvider>();
    final savedProvider = context.watch<SavedProvider>();

    final recentlyAdded = savedProvider.customSubstitutions.take(4).toList();
    final favoriteItems = substitutionProvider
        .resolveSubstitutionsByKeys(savedProvider.favoriteSubstitutionKeys)
        .take(4)
        .toList();
    final totalSaved = savedProvider.totalSavedSubstitutionCount;
    final favoritesCount = savedProvider.favoriteSubstitutionKeys.length;
    final customCount = savedProvider.customSubstitutions.length;

    final trimmedQuery = _liveQuery.trim();
    final isSearching = trimmedQuery.isNotEmpty;
    final isBySubstitute = _searchMode == IngredientSearchMode.bySubstitute;
    final matchedCards = isSearching && !isBySubstitute
        ? savedProvider.searchSubstitutionCards(trimmedQuery)
        : const [];
    final matchedIngredients = isSearching && !isBySubstitute
        ? substitutionProvider.ingredients.where((ingredient) {
            final q = trimmedQuery.toLowerCase();
            return ingredient.name.toLowerCase().contains(q) ||
                ingredient.category.toLowerCase().contains(q) ||
                ingredient.substitutions.any(
                  (sub) => sub.name.toLowerCase().contains(q),
                );
          }).toList()
        : const [];
    final reverseCardMatches = isSearching && isBySubstitute
        ? savedProvider.searchCardsBySubstitute(trimmedQuery)
        : const [];
    final reverseGuideMatches = isSearching && isBySubstitute
        ? substitutionProvider.searchGuidesBySubstitute(trimmedQuery)
        : const [];

    return Scaffold(
      body: SafeArea(
        child: substitutionProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: AppSpacing.screenPadding,
                children: [
                  Row(
                    children: [
                      const AppLogo(size: 48),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppConstants.appName,
                              style: theme.textTheme.titleLarge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Smart offline swaps for every recipe',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppSearchBar(
                    controller: _searchController,
                    hintText: isBySubstitute
                        ? 'Search a substitute (e.g., yogurt, oat milk)'
                        : AppStrings.searchHint,
                    onChanged: _onSearchChanged,
                    onSubmitted: _submitSearch,
                    onClear: _clearSearch,
                    trailingAction: isSearching
                        ? IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: _clearSearch,
                          )
                        : IconButton(
                            tooltip: 'Browse all substitutions',
                            icon: Icon(
                              Icons.arrow_forward_rounded,
                              color: colorScheme.primary,
                            ),
                            onPressed: () =>
                                _submitSearch(_searchController.text),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<IngredientSearchMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: IngredientSearchMode.byOriginal,
                          icon: Icon(Icons.kitchen_outlined, size: 16),
                          label: Text(
                            'By Original',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ButtonSegment(
                          value: IngredientSearchMode.bySubstitute,
                          icon: Icon(Icons.swap_horiz_rounded, size: 16),
                          label: Text(
                            'By Substitute',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      selected: {_searchMode},
                      onSelectionChanged: (selection) =>
                          setState(() => _searchMode = selection.first),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (isSearching && isBySubstitute) ...[
                    if (reverseCardMatches.isEmpty &&
                        reverseGuideMatches.isEmpty)
                      EmptyStateView(
                        icon: Icons.search_off_rounded,
                        title: 'No original ingredients found',
                        subtitle:
                            'No saved cards or guides use "$trimmedQuery" as a substitute yet.',
                        actionLabel: 'Save Substitution Card',
                        onAction: _openSaveSubstitutionCard,
                      )
                    else ...[
                      if (reverseCardMatches.isNotEmpty) ...[
                        SectionHeader(
                          title: 'Saved Cards Using "$trimmedQuery"',
                          subtitle:
                              'Original ingredients this substitute can replace.',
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
                              replacesIngredientName: match.card.originalName,
                              category: match.card.category,
                              originalQuantity: match.card.hasOriginalQuantity
                                  ? match.card.originalQuantity!
                                  : 'As needed',
                              replacementQuantity:
                                  match.substitute.displayQuantity,
                              badgeText: 'Saved Card',
                              onTap: () => Navigator.of(context).pushNamed(
                                AppRoutes.substitutionCardDetail,
                                arguments: match.card,
                              ),
                            ),
                          ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (reverseGuideMatches.isNotEmpty) ...[
                        SectionHeader(
                          title: 'Guides Using "$trimmedQuery"',
                          subtitle:
                              'Tap any match to view ratios and dietary details.',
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
                              replacesIngredientName: match.ingredient.name,
                              category: match.ingredient.category,
                              originalQuantity: match.ingredient.defaultUnit,
                              replacementQuantity: match.substitution.ratio,
                              onTap: () => Navigator.of(context).pushNamed(
                                AppRoutes.ingredientDetail,
                                arguments: match.ingredient,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ] else if (isSearching) ...[
                    if (matchedCards.isEmpty && matchedIngredients.isEmpty)
                      EmptyStateView(
                        icon: Icons.search_off_rounded,
                        title: 'No matches for "$trimmedQuery"',
                        subtitle:
                            'No saved substitute cards or guide entries matched this ingredient.',
                        actionLabel: 'Save Substitution Card',
                        onAction: _openSaveSubstitutionCard,
                      )
                    else ...[
                      if (matchedCards.isNotEmpty) ...[
                        SectionHeader(
                          title: 'Saved Substitute Cards',
                          subtitle:
                              'Instant matches for "$trimmedQuery" ranked by original ingredient.',
                          count: matchedCards.length,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        for (final card in matchedCards)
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
                              onDelete: () => confirmAndDeleteSubstitutionCard(
                                context,
                                card,
                              ),
                            ),
                          ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (matchedIngredients.isNotEmpty) ...[
                        SectionHeader(
                          title: 'Ingredient Guides',
                          count: matchedIngredients.length,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        for (final ingredient in matchedIngredients)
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
                    ],
                  ] else ...[
                    _SavedSummaryBanner(
                    totalSaved: totalSaved,
                    favoritesCount: favoritesCount,
                    customCount: customCount,
                    onAddTap: _openAddSubstitution,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Save Substitution Card',
                    icon: Icons.style_outlined,
                    variant: AppButtonVariant.tonal,
                    isFullWidth: true,
                    onPressed: _openSaveSubstitutionCard,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Add Missing Original Ingredient',
                    icon: Icons.kitchen_outlined,
                    variant: AppButtonVariant.outlined,
                    isFullWidth: true,
                    onPressed: _openAddOriginalIngredient,
                  ),
                  if (savedProvider.substitutionCards.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    SectionHeader(
                      title: 'Substitution Cards',
                      count: savedProvider.substitutionCards.length,
                      actionLabel: 'New card',
                      onAction: _openSaveSubstitutionCard,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    CategoryFilterBar(
                      selectedCategory: _selectedCardCategory,
                      padding: EdgeInsets.zero,
                      onCategorySelected: (category) =>
                          setState(() => _selectedCardCategory = category),
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    Builder(
                      builder: (context) {
                        final filteredCards = savedProvider
                            .searchSubstitutionCards(
                              '',
                              categoryFilter: _selectedCardCategory,
                            );
                        if (filteredCards.isEmpty) {
                          return _EmptyDashboardCard(
                            icon: Icons.filter_list_off_rounded,
                            iconColor: colorScheme.primary,
                            title: 'No cards in $_selectedCardCategory',
                            subtitle:
                                'Choose another category or clear the filter to view all saved cards.',
                            buttonLabel: 'Show All Categories',
                            onTap: () =>
                                setState(() => _selectedCardCategory = null),
                          );
                        }
                        return Column(
                          children: [
                            for (final card in filteredCards.take(3))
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
                          ],
                        );
                      },
                    ),
                  ],
                  if (savedProvider.originalIngredients.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    SectionHeader(
                      title: 'Missing Ingredients',
                      count: savedProvider.originalIngredients.length,
                      actionLabel: 'Add more',
                      onAction: _openAddOriginalIngredient,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    for (final entry in savedProvider.originalIngredients.take(
                      3,
                    ))
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: CategoryStyle.forCategory(entry.category)
                                    .color
                                    .withValues(
                                      alpha:
                                          theme.brightness == Brightness.dark
                                          ? 0.22
                                          : 0.12,
                                    ),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.md,
                                ),
                              ),
                              child: Icon(
                                CategoryStyle.forCategory(entry.category).icon,
                                color: CategoryStyle.forCategory(
                                  entry.category,
                                ).color,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              entry.name,
                              style: theme.textTheme.titleSmall,
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Wrap(
                                spacing: AppSpacing.xs - 2,
                                runSpacing: AppSpacing.xxs,
                                children: [
                                  CategoryLabel.forCategory(entry.category),
                                  if (entry.hasQuantity)
                                    CategoryLabel(label: entry.quantity!),
                                ],
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Remove ingredient',
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () => savedProvider
                                  .removeOriginalIngredient(entry.id),
                            ),
                            onTap: () {
                              final matched = substitutionProvider
                                  .findMatchingIngredient(entry.name);
                              if (matched != null) {
                                Navigator.of(context).pushNamed(
                                  AppRoutes.ingredientDetail,
                                  arguments: matched,
                                );
                              } else {
                                _submitSearch(entry.name);
                              }
                            },
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  SectionHeader(
                    title: 'Recently Added',
                    count: savedProvider.customSubstitutions.length,
                    actionLabel: 'Add new',
                    onAction: _openAddSubstitution,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (recentlyAdded.isEmpty)
                    _EmptyDashboardCard(
                      icon: Icons.add_circle_outline_rounded,
                      iconColor: colorScheme.primary,
                      title: 'No custom substitutions yet',
                      subtitle:
                          'Add your own trusted ingredient swaps to access them anytime offline.',
                      buttonLabel: 'Add Substitution',
                      onTap: _openAddSubstitution,
                    )
                  else
                    for (final item in recentlyAdded)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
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
                      ),
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(
                    title: 'Favourite Substitutions',
                    count: favoritesCount,
                    actionLabel: 'Browse all',
                    onAction: widget.onOpenSearch,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (favoriteItems.isEmpty)
                    _EmptyDashboardCard(
                      icon: Icons.favorite_border_rounded,
                      iconColor: colorScheme.secondary,
                      title: 'No favourites saved yet',
                      subtitle:
                          'Tap the heart icon on any substitution to pin it here for quick cooking.',
                      buttonLabel: 'Browse Ingredients',
                      onTap: widget.onOpenSearch,
                    )
                  else
                    for (final item in favoriteItems)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: CompactSubstitutionTile(
                          item: item,
                          isFavorite: true,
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
                      ),
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(
                    title: 'Cooking Notes',
                    count: savedProvider.cookingNotes.length,
                    actionLabel: 'Add note',
                    onAction: _openAddCookingNote,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (savedProvider.cookingNotes.isEmpty)
                    _EmptyDashboardCard(
                      icon: Icons.edit_note_rounded,
                      iconColor: colorScheme.tertiary,
                      title: 'Capture your cooking observations',
                      subtitle:
                          'Record prep instructions, taste differences, and texture changes after trying a swap.',
                      buttonLabel: 'Add Cooking Note',
                      onTap: _openAddCookingNote,
                    )
                  else
                    for (final note in savedProvider.cookingNotes.take(2))
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: CookingNoteCard(
                          note: note,
                          onEdit: () => Navigator.of(context).pushNamed(
                            AppRoutes.addCookingNote,
                            arguments: CookingNoteRouteArgs(existingNote: note),
                          ),
                          onDelete: () =>
                              savedProvider.deleteCookingNote(note.id),
                        ),
                      ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _SavedSummaryBanner extends StatelessWidget {
  const _SavedSummaryBanner({
    required this.totalSaved,
    required this.favoritesCount,
    required this.customCount,
    required this.onAddTap,
  });

  final int totalSaved;
  final int favoritesCount;
  final int customCount;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadii.heroRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF214632), Color(0xFF172E22)]
              : const [AppColors.herbGreen, AppColors.herbGreenDeep],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -12,
            child: Icon(
              Icons.bookmark_added_rounded,
              size: 96,
              color: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$totalSaved',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 40,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Total Saved Substitutions',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '$favoritesCount ${favoritesCount == 1 ? 'favourite' : 'favourites'}  •  $customCount custom added',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Add Substitution',
                icon: Icons.add_rounded,
                variant: AppButtonVariant.onDark,
                isFullWidth: true,
                onPressed: onAddTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyDashboardCard extends StatelessWidget {
  const _EmptyDashboardCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(subtitle, style: theme.textTheme.bodySmall),
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onTap,
                    child: Text(buttonLabel),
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
