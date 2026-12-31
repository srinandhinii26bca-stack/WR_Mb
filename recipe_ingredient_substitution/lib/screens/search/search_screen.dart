import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/dietary_tag.dart';
import '../../providers/saved_provider.dart';
import '../../providers/substitution_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/dietary_filter_chip.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/ingredient_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<SubstitutionProvider>();
    final savedProvider = context.watch<SavedProvider>();
    final results = provider.filteredIngredients;

    if (_controller.text != provider.searchQuery) {
      _controller.value = TextEditingValue(
        text: provider.searchQuery,
        selection: TextSelection.collapsed(offset: provider.searchQuery.length),
      );
    }

    final hasFilters =
        provider.searchQuery.trim().isNotEmpty ||
        provider.activeFilters.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.searchTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: AppStrings.searchHint,
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: theme.colorScheme.primary,
                ),
                suffixIcon: provider.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _controller.clear();
                          provider.updateSearchQuery('');
                        },
                      )
                    : null,
              ),
              onChanged: provider.updateSearchQuery,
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
                  selected: provider.activeFilters.contains(tag),
                  onSelected: (_) => provider.toggleFilter(tag),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${results.length} ${results.length == 1 ? 'ingredient' : 'ingredients'} found',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (hasFilters)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                    ),
                    onPressed: () {
                      _controller.clear();
                      provider.clearFilters();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Reset'),
                  ),
              ],
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: 'No matching ingredients',
                    subtitle:
                        'Try a different keyword or remove a dietary filter to see more swaps.',
                    actionLabel: hasFilters ? 'Clear Filters' : null,
                    onAction: hasFilters
                        ? () {
                            _controller.clear();
                            provider.clearFilters();
                          }
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.xs,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    itemCount: results.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final ingredient = results[index];
                      return IngredientCard(
                        ingredient: ingredient,
                        isFavorite: savedProvider.isFavorite(ingredient.id),
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.ingredientDetail,
                          arguments: ingredient,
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
