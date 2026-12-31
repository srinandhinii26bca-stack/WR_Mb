import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/saved_provider.dart';
import '../../providers/substitution_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/compact_substitution_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenSearch});

  final VoidCallback onOpenSearch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch(String value) {
    context.read<SubstitutionProvider>().updateSearchQuery(value.trim());
    widget.onOpenSearch();
  }

  void _openAddSubstitution() {
    Navigator.of(context).pushNamed(AppRoutes.addSubstitution);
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

    return Scaffold(
      body: SafeArea(
        child: substitutionProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: AppSpacing.screenPadding,
                children: [
                  // 1. Application logo and name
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

                  // 2. Search ingredient bar
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _submitSearch,
                    decoration: InputDecoration(
                      hintText: AppStrings.searchHint,
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: colorScheme.primary,
                      ),
                      suffixIcon: IconButton(
                        tooltip: 'Search ingredients',
                        icon: Icon(
                          Icons.arrow_forward_rounded,
                          color: colorScheme.primary,
                        ),
                        onPressed: () => _submitSearch(_searchController.text),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // 3. Total saved substitution count + 4. Add substitution button
                  _SavedSummaryBanner(
                    totalSaved: totalSaved,
                    favoritesCount: favoritesCount,
                    customCount: customCount,
                    onAddTap: _openAddSubstitution,
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // 5. Recently added substitutions
                  _SectionHeader(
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

                  // 6. Favourite substitutions
                  _SectionHeader(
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
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.herbGreenDeep,
                  ),
                  onPressed: onAddTap,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Add Substitution'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final int count;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: theme.textTheme.titleLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: AppRadii.badgeRadius,
                ),
                child: Text(
                  '$count',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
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
