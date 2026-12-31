import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/quantity_converter.dart';
import '../../core/utils/ratio_formatter.dart';
import '../../models/substitution_card_record.dart';
import '../../providers/saved_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/widgets.dart';

/// Full detail view for a saved [SubstitutionCardRecord], displaying the
/// original ingredient, interactive kitchen quantity converter, available
/// replacements with scaled quantities, cooking notes, and creation date.
class SubstitutionCardDetailScreen extends StatefulWidget {
  const SubstitutionCardDetailScreen({super.key, required this.initialCard});

  final SubstitutionCardRecord initialCard;

  @override
  State<SubstitutionCardDetailScreen> createState() =>
      _SubstitutionCardDetailScreenState();
}

class _SubstitutionCardDetailScreenState
    extends State<SubstitutionCardDetailScreen> {
  static const List<double> _quickScales = [0.5, 1.0, 2.0, 3.0];

  late double _baseAmount;
  late KitchenUnit _baseUnit;
  late double _targetAmount;
  late KitchenUnit _targetUnit;
  final Map<int, KitchenUnit> _optionUnitOverrides = {};

  @override
  void initState() {
    super.initState();
    _syncBaseFromCard(widget.initialCard);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SavedProvider>().recordCardUsage(widget.initialCard.id);
      }
    });
  }

  void _syncBaseFromCard(SubstitutionCardRecord card) {
    final parsed = card.hasOriginalQuantity
        ? QuantityConverter.parseQuantity(card.originalQuantity!)
        : null;
    _baseAmount = parsed?.amount ?? 1.0;
    _baseUnit = parsed?.unit ?? KitchenUnit.cup;
    _targetAmount = _baseAmount;
    _targetUnit = _baseUnit;
  }

  double get _scaleFactor {
    final baseMl = _baseAmount * _baseUnit.mlEquivalent;
    if (baseMl <= 0) return 1.0;
    final targetMl = _targetAmount * _targetUnit.mlEquivalent;
    return targetMl / baseMl;
  }

  void _resetConverter() {
    setState(() {
      _targetAmount = _baseAmount;
      _targetUnit = _baseUnit;
      _optionUnitOverrides.clear();
    });
  }

  void _stepAmount(double delta) {
    setState(() {
      final step = switch (_targetUnit) {
        KitchenUnit.gram || KitchenUnit.ml => 15.0,
        KitchenUnit.cup => 0.25,
        _ => 0.5,
      };
      final next = _targetAmount + (delta * step);
      _targetAmount = next < step ? step : next;
    });
  }

  void _switchTargetUnit(KitchenUnit newUnit) {
    setState(() {
      _targetAmount = QuantityConverter.convert(
        amount: _targetAmount,
        from: _targetUnit,
        to: newUnit,
      );
      _targetUnit = newUnit;
    });
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SubstitutionCardRecord card,
  ) async {
    final deleted = await confirmAndDeleteSubstitutionCard(context, card);
    if (deleted && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final savedProvider = context.watch<SavedProvider>();

    SubstitutionCardRecord card = widget.initialCard;
    for (final item in savedProvider.substitutionCards) {
      if (item.id == widget.initialCard.id) {
        card = item;
        break;
      }
    }

    final style = CategoryStyle.forCategory(card.category);
    final originalQtyText = card.hasOriginalQuantity
        ? card.originalQuantity!
        : 'As needed';
    final wasUpdated =
        card.updatedAt.difference(card.createdAt).inSeconds.abs() >= 60;
    final scaleFactor = _scaleFactor;
    final isScaled = (scaleFactor - 1.0).abs() >= 0.01;
    final equivalents = QuantityConverter.commonEquivalents(
      ParsedQuantity(amount: _targetAmount, unit: _targetUnit),
    );
    final targetDisplay = _targetUnit.formatWithAmount(_targetAmount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Substitution Details'),
        actions: [
          FavouriteIconButton(
            isFavourite: card.isFavorite,
            onPressed: () => toggleCardFavouriteWithFeedback(context, card),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: IconButton(
              tooltip: 'Edit card',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(
                context,
              ).pushNamed(AppRoutes.saveSubstitutionCard, arguments: card),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          // Original Ingredient Header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: style.color.withValues(
                            alpha: isDark ? 0.22 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: Icon(style.icon, color: style.color, size: 30),
                      ),
                      const SizedBox(width: AppSpacing.sm + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ORIGINAL INGREDIENT',
                              style: theme.textTheme.labelSmall?.copyWith(
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              card.originalName,
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.xs - 2,
                              runSpacing: AppSpacing.xxs,
                              children: [
                                CategoryLabel.forCategory(
                                  card.category,
                                  showIcon: true,
                                ),
                                CategoryLabel(
                                  label: 'Qty: $originalQtyText',
                                  icon: Icons.scale_outlined,
                                ),
                                if (card.rating != null)
                                  CategoryLabel(
                                    label: '${card.rating} / 5',
                                    icon: Icons.star_rounded,
                                    color: isDark
                                        ? const Color(0xFFF6D28B)
                                        : const Color(0xFF7D5308),
                                    backgroundColor: AppColors.saffron
                                        .withValues(
                                          alpha: isDark ? 0.28 : 0.18,
                                        ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (card.dietaryTags.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.xs - 2,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        for (final tag in card.dietaryTags)
                          CategoryLabel(
                            label: tag.label,
                            icon: CategoryStyle.iconForDietaryTag(tag),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Creation & Update Metadata
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Created on ${RatioFormatter.formatFullDateTime(card.createdAt)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (wasUpdated) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Icon(
                          Icons.update_rounded,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Last updated ${RatioFormatter.formatFullDateTime(card.updatedAt)}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Interactive Kitchen Quantity Converter
          InfoSectionCard(
            title: 'Quantity Converter',
            subtitle:
                'Scale your recipe and convert between teaspoons, tablespoons, cups, grams, and ml.',
            icon: Icons.calculate_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton.outlined(
                      tooltip: 'Decrease quantity',
                      onPressed: () => _stepAmount(-1),
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          targetDisplay,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: 'Increase quantity',
                      onPressed: () => _stepAmount(1),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<KitchenUnit>(
                  initialValue: _targetUnit,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Convert unit',
                    prefixIcon: Icon(Icons.straighten_rounded),
                  ),
                  items: [
                    for (final unit in KitchenUnit.values)
                      DropdownMenuItem(
                        value: unit,
                        child: Text('${unit.label} (${unit.symbol})'),
                      ),
                  ],
                  onChanged: (unit) {
                    if (unit != null) _switchTargetUnit(unit);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    for (final scale in _quickScales)
                      ChoiceChip(
                        label: Text(
                          '${QuantityConverter.formatAmount(scale)}×',
                        ),
                        selected: (scaleFactor - scale).abs() < 0.02,
                        onSelected: (_) => setState(() {
                          _targetAmount = QuantityConverter.convert(
                            amount: _baseAmount * scale,
                            from: _baseUnit,
                            to: _targetUnit,
                          );
                        }),
                      ),
                    if (isScaled || _targetUnit != _baseUnit)
                      ActionChip(
                        avatar: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Reset'),
                        onPressed: _resetConverter,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.6,
                    ),
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Equivalent: ${equivalents.join('  •  ')}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Gram equivalents use a water-based kitchen estimate (1 cup ≈ 240 g).',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Available Replacements & Scaled Quantities
          SectionHeader(
            title: 'Available Replacements',
            subtitle:
                'Recommended replacement quantities update live with the converter.',
            count: card.substitutes.length,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < card.substitutes.length; i++)
            _buildReplacementCard(
              context: context,
              index: i,
              substitute: card.substitutes[i],
              originalDisplay: isScaled ? targetDisplay : originalQtyText,
              scaleFactor: scaleFactor,
            ),
          const SizedBox(height: AppSpacing.lg),

          // Cooking Notes Section
          const SectionHeader(
            title: 'Cooking Notes',
            subtitle: 'Personal observations saved with this card.',
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!card.hasCookingNotes)
            InfoSectionCard(
              title: 'No cooking notes yet',
              subtitle:
                  'Add preparation steps, taste differences, texture changes, or tips after trying a replacement.',
              icon: Icons.edit_note_rounded,
              child: AppButton(
                label: 'Add Cooking Notes',
                icon: Icons.edit_outlined,
                variant: AppButtonVariant.tonal,
                onPressed: () => Navigator.of(
                  context,
                ).pushNamed(AppRoutes.saveSubstitutionCard, arguments: card),
              ),
            )
          else
            InfoSectionCard(
              title: 'Recorded Observations',
              icon: Icons.edit_note_rounded,
              iconColor: colorScheme.secondary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (card.rating != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        children: [
                          for (var star = 1; star <= 5; star++)
                            Icon(
                              card.rating! >= star
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 20,
                              color: card.rating! >= star
                                  ? AppColors.saffron
                                  : colorScheme.outline,
                            ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${card.rating} out of 5',
                            style: theme.textTheme.labelMedium,
                          ),
                        ],
                      ),
                    ),
                  if (card.experience.isNotEmpty)
                    _DetailNoteBlock(
                      icon: Icons.menu_book_outlined,
                      label: 'Personal Experience',
                      value: card.experience,
                      iconColor: colorScheme.primary,
                    ),
                  if (card.preparationInstructions.isNotEmpty)
                    _DetailNoteBlock(
                      icon: Icons.format_list_numbered_rounded,
                      label: 'Preparation Instructions',
                      value: card.preparationInstructions,
                      iconColor: AppColors.dairyTint,
                    ),
                  if (card.tasteDifference.isNotEmpty)
                    _DetailNoteBlock(
                      icon: Icons.restaurant_outlined,
                      label: 'Taste Differences',
                      value: card.tasteDifference,
                      iconColor: colorScheme.secondary,
                    ),
                  if (card.textureChanges.isNotEmpty)
                    _DetailNoteBlock(
                      icon: Icons.grain_rounded,
                      label: 'Texture Changes',
                      value: card.textureChanges,
                      iconColor: AppColors.grainTint,
                    ),
                  if (card.otherObservations.isNotEmpty)
                    _DetailNoteBlock(
                      icon: Icons.lightbulb_outline_rounded,
                      label: 'Other Observations',
                      value: card.otherObservations,
                      iconColor: colorScheme.tertiary,
                    ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border(
              top: BorderSide(color: colorScheme.outlineVariant, width: 1),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Delete',
                    icon: Icons.delete_outline_rounded,
                    variant: AppButtonVariant.outlined,
                    onPressed: () => _confirmDelete(context, card),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: AppButton(
                    label: 'Edit Card',
                    icon: Icons.edit_outlined,
                    onPressed: () => Navigator.of(context).pushNamed(
                      AppRoutes.saveSubstitutionCard,
                      arguments: card,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReplacementCard({
    required BuildContext context,
    required int index,
    required SubstituteOption substitute,
    required String originalDisplay,
    required double scaleFactor,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final rawQty = substitute.displayQuantity;
    final parsedSub = substitute.hasQuantity
        ? QuantityConverter.parseQuantity(rawQty)
        : null;
    final overrideUnit = _optionUnitOverrides[index];
    final isSimpleSingleQuantity =
        parsedSub != null &&
        !rawQty.contains('+') &&
        !rawQty.toLowerCase().contains('and');

    String displayReplacement;
    if (isSimpleSingleQuantity && overrideUnit != null) {
      final converted = QuantityConverter.convert(
        amount: parsedSub.amount * scaleFactor,
        from: parsedSub.unit,
        to: overrideUnit,
      );
      displayReplacement = overrideUnit.formatWithAmount(converted);
    } else if (substitute.hasQuantity) {
      displayReplacement = QuantityConverter.scaleQuantityText(
        rawQty,
        scaleFactor,
      );
    } else {
      displayReplacement = 'As needed';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CategoryLabel(
                    label: 'Option ${index + 1}',
                    color: colorScheme.onPrimaryContainer,
                    backgroundColor: colorScheme.primaryContainer,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      substitute.name,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(
                    alpha: isDark ? 0.5 : 0.4,
                  ),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.scale_outlined,
                      size: 18,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        RatioFormatter.summarizeUnit(
                          originalDisplay,
                          displayReplacement,
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (isSimpleSingleQuantity) ...[
                const SizedBox(height: AppSpacing.xs + 2),
                Wrap(
                  spacing: AppSpacing.xs - 2,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    for (final unit in const [
                      KitchenUnit.tsp,
                      KitchenUnit.tbsp,
                      KitchenUnit.cup,
                      KitchenUnit.gram,
                    ])
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(unit.symbol),
                        selected: (overrideUnit ?? parsedSub.unit) == unit,
                        onSelected: (_) => setState(() {
                          _optionUnitOverrides[index] = unit;
                        }),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailNoteBlock extends StatelessWidget {
  const _DetailNoteBlock({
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
      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelMedium),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
