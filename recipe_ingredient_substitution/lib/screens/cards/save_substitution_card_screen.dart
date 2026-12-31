import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/form_validators.dart';
import '../../models/dietary_tag.dart';
import '../../models/substitution_card_record.dart';
import '../../providers/saved_provider.dart';
import '../../widgets/widgets.dart';

class _SubInputGroup {
  _SubInputGroup({String name = '', String quantity = ''})
    : nameController = TextEditingController(text: name),
      quantityController = TextEditingController(text: quantity);

  final TextEditingController nameController;
  final TextEditingController quantityController;

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
  }
}

/// Unified form combining Original Ingredient, Substitute Ingredients, and
/// Cooking Notes into a single validated Substitution Card with Save & Cancel.
class SaveSubstitutionCardScreen extends StatefulWidget {
  const SaveSubstitutionCardScreen({super.key, this.existingCard});

  final SubstitutionCardRecord? existingCard;

  @override
  State<SaveSubstitutionCardScreen> createState() =>
      _SaveSubstitutionCardScreenState();
}

class _SaveSubstitutionCardScreenState
    extends State<SaveSubstitutionCardScreen> {
  static const List<String> _categories = AppCategories.all;

  static const List<String> _quickQuantities = [
    '1 cup',
    '1/2 cup',
    '1 tbsp',
    '1 tsp',
    '100 g',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _originalNameController;
  late final TextEditingController _originalQuantityController;
  late final List<_SubInputGroup> _substituteGroups;
  late final TextEditingController _experienceController;
  late final TextEditingController _prepController;
  late final TextEditingController _tasteController;
  late final TextEditingController _textureController;
  late final TextEditingController _observationsController;

  late final List<String> _availableCategories;
  late String _selectedCategory;
  int? _rating;
  bool _isFavorite = false;
  late Set<DietaryTag> _selectedTags;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _duplicateError;

  bool get _isEditing => widget.existingCard != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingCard;
    _originalNameController = TextEditingController(
      text: existing?.originalName ?? '',
    )..addListener(_markDirty);
    _originalQuantityController = TextEditingController(
      text: existing?.originalQuantity ?? '',
    )..addListener(_markDirty);
    _availableCategories = [
      ..._categories,
      if (existing != null && !_categories.contains(existing.category))
        existing.category,
    ];
    _selectedCategory = existing?.category ?? _categories.first;

    if (existing != null && existing.substitutes.isNotEmpty) {
      _substituteGroups = [
        for (final sub in existing.substitutes)
          _SubInputGroup(name: sub.name, quantity: sub.quantity ?? ''),
      ];
    } else {
      _substituteGroups = [_SubInputGroup()];
    }
    for (final group in _substituteGroups) {
      group.nameController.addListener(_onSubstituteTextChanged);
      group.quantityController.addListener(_markDirty);
    }

    _experienceController = TextEditingController(
      text: existing?.experience ?? '',
    )..addListener(_markDirty);
    _prepController = TextEditingController(
      text: existing?.preparationInstructions ?? '',
    )..addListener(_markDirty);
    _tasteController = TextEditingController(
      text: existing?.tasteDifference ?? '',
    )..addListener(_markDirty);
    _textureController = TextEditingController(
      text: existing?.textureChanges ?? '',
    )..addListener(_markDirty);
    _observationsController = TextEditingController(
      text: existing?.otherObservations ?? '',
    )..addListener(_markDirty);

    _rating = existing?.rating;
    _isFavorite = existing?.isFavorite ?? false;
    _selectedTags = Set<DietaryTag>.from(existing?.dietaryTags ?? const []);
  }

  void _markDirty() {
    if (!_isDirty) {
      _isDirty = true;
    }
  }

  void _onSubstituteTextChanged() {
    _markDirty();
    if (_duplicateError != null) {
      setState(() => _duplicateError = null);
    }
  }

  @override
  void dispose() {
    _originalNameController.dispose();
    _originalQuantityController.dispose();
    for (final group in _substituteGroups) {
      group.dispose();
    }
    _experienceController.dispose();
    _prepController.dispose();
    _tasteController.dispose();
    _textureController.dispose();
    _observationsController.dispose();
    super.dispose();
  }

  void _addSubstituteRow() {
    setState(() {
      final group = _SubInputGroup();
      group.nameController.addListener(_onSubstituteTextChanged);
      group.quantityController.addListener(_markDirty);
      _substituteGroups.add(group);
      _isDirty = true;
    });
  }

  void _removeSubstituteRow(int index) {
    if (_substituteGroups.length <= 1) return;
    setState(() {
      final removed = _substituteGroups.removeAt(index);
      removed.dispose();
      _duplicateError = null;
      _isDirty = true;
    });
  }

  bool _hasDuplicateSubstitutes() {
    return FormValidators.hasDuplicateNames(
      _substituteGroups.map((group) => group.nameController.text),
    );
  }

  Future<void> _handleCancel() async {
    if (!_isDirty) {
      Navigator.of(context).pop();
      return;
    }

    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text(
          'You have unsaved details on this substitution card. Discard them and go back?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep Editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );

    if (shouldDiscard == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;

    final isFormValid = _formKey.currentState!.validate();
    final hasDuplicates = _hasDuplicateSubstitutes();
    if (hasDuplicates) {
      setState(() {
        _duplicateError =
            'Each substitute ingredient must have a unique name.';
      });
    } else if (_duplicateError != null) {
      setState(() => _duplicateError = null);
    }

    if (!isFormValid || hasDuplicates) {
      showAppNotification(
        context,
        'Please fix the highlighted fields before saving.',
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);
    final savedProvider = context.read<SavedProvider>();
    final card = await savedProvider.saveSubstitutionCard(
      existingId: widget.existingCard?.id,
      existingCreatedAt: widget.existingCard?.createdAt,
      originalName: _originalNameController.text,
      category: _selectedCategory,
      originalQuantity: _originalQuantityController.text,
      substitutes: [
        for (final group in _substituteGroups)
          SubstituteOption(
            name: group.nameController.text,
            quantity: group.quantityController.text,
          ),
      ],
      experience: _experienceController.text,
      preparationInstructions: _prepController.text,
      tasteDifference: _tasteController.text,
      textureChanges: _textureController.text,
      otherObservations: _observationsController.text,
      rating: _rating,
      dietaryTags: _selectedTags.toList(),
      isFavorite: _isFavorite,
      usageCount: widget.existingCard?.usageCount,
    );

    if (!mounted) return;
    showAppNotification(
      context,
      _isEditing
          ? 'Updated substitution card for ${card.originalName}.'
          : 'Saved substitution card for ${card.originalName}.',
    );
    Navigator.of(context).pop(card);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleCancel();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Cancel',
            icon: const Icon(Icons.close_rounded),
            onPressed: _handleCancel,
          ),
          title: Text(
            _isEditing ? 'Edit Substitution Card' : 'New Substitution Card',
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            children: [
              // Section 1: Original Ingredient
              InfoSectionCard(
                title: '1. Original Ingredient',
                subtitle: 'Enter the ingredient your recipe calls for.',
                icon: Icons.kitchen_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppTextField(
                      controller: _originalNameController,
                      labelText: 'Original ingredient name *',
                      hintText: 'e.g., Buttermilk, Heavy Cream, Egg',
                      prefixIcon: Icons.restaurant_outlined,
                      textCapitalization: TextCapitalization.words,
                      validator: (value) {
                        final existingCards = context
                            .read<SavedProvider>()
                            .substitutionCards
                            .map((c) => c.originalName);
                        return FormValidators.validateIngredientName(
                          value,
                          label: 'Original ingredient name',
                          existingNames: existingCards,
                          ignoreName: widget.existingCard?.originalName,
                          duplicateMessage:
                              'A substitution card for "${value?.trim()}" already exists. Edit the existing card instead.',
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Category *',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: [
                        for (final category in _availableCategories)
                          DropdownMenuItem(
                            value: category,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CategoryStyle.forCategory(category).icon,
                                  size: 18,
                                  color: CategoryStyle.forCategory(
                                    category,
                                  ).color,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(category, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedCategory = value;
                            _isDirty = true;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: _originalQuantityController,
                      labelText: 'Quantity (optional)',
                      hintText: 'e.g., 1 cup, 2 tbsp, 200 g',
                      prefixIcon: Icons.scale_outlined,
                      validator: (value) => FormValidators.validateQuantity(
                        value,
                        label: 'Quantity',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        for (final amount in _quickQuantities)
                          ActionChip(
                            label: Text(amount),
                            onPressed: () {
                              _originalQuantityController.text = amount;
                              _originalQuantityController.selection =
                                  TextSelection.collapsed(
                                    offset: amount.length,
                                  );
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Section 2: Substitute Ingredients
              InfoSectionCard(
                title:
                    '2. Substitute Ingredients (${_substituteGroups.length})',
                subtitle:
                    'Add one or more substitutes. Replacement quantity is optional.',
                icon: Icons.swap_horiz_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_duplicateError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.xs + 2),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: colorScheme.onErrorContainer,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  _duplicateError!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onErrorContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    for (var i = 0; i < _substituteGroups.length; i++) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.45,
                          ),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CategoryLabel(
                                  label: 'Substitute #${i + 1}',
                                  color: colorScheme.onPrimaryContainer,
                                  backgroundColor: colorScheme.primaryContainer,
                                ),
                                const Spacer(),
                                if (_substituteGroups.length > 1)
                                  IconButton(
                                    tooltip: 'Remove substitute #${i + 1}',
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: colorScheme.error,
                                      size: 20,
                                    ),
                                    onPressed: () => _removeSubstituteRow(i),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs + 2),
                            AppTextField(
                              controller: _substituteGroups[i].nameController,
                              labelText: 'Substitute name *',
                              hintText: 'e.g., Milk + Lemon Juice',
                              prefixIcon: Icons.swap_horiz_rounded,
                              textCapitalization: TextCapitalization.words,
                              validator: (value) =>
                                  FormValidators.validateIngredientName(
                                    value,
                                    label: 'Substitute name',
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AppTextField(
                              controller:
                                  _substituteGroups[i].quantityController,
                              labelText: 'Replacement quantity (optional)',
                              hintText: 'e.g., 1 cup, 2 tbsp, 3 tsp, 150 g',
                              prefixIcon: Icons.scale_outlined,
                              validator: (value) =>
                                  FormValidators.validateQuantity(
                                    value,
                                    label: 'Replacement quantity',
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            QuantityUnitChips(
                              controller:
                                  _substituteGroups[i].quantityController,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    AppButton(
                      label: 'Add Another Substitute',
                      icon: Icons.add_rounded,
                      variant: AppButtonVariant.tonal,
                      isFullWidth: true,
                      onPressed: _addSubstituteRow,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Section 3: Cooking Notes
              InfoSectionCard(
                title: '3. Cooking Notes (optional)',
                subtitle:
                    'Record experience, prep steps, taste, texture, and observations.',
                icon: Icons.edit_note_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How well did it work?',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      children: [
                        for (var star = 1; star <= 5; star++)
                          IconButton(
                            tooltip: 'Rate $star of 5',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() {
                              _rating = _rating == star ? null : star;
                              _isDirty = true;
                            }),
                            icon: Icon(
                              (_rating ?? 0) >= star
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: (_rating ?? 0) >= star
                                  ? AppColors.saffron
                                  : colorScheme.outline,
                              size: 28,
                            ),
                          ),
                        if (_rating != null)
                          Text(
                            '$_rating / 5',
                            style: theme.textTheme.labelLarge,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: _experienceController,
                      labelText: 'Cooking experience',
                      hintText: 'e.g., Worked wonderfully in weekend waffles.',
                      maxLines: 2,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: _prepController,
                      labelText: 'Preparation instructions',
                      hintText: 'e.g., Let sit 5-10 minutes to curdle.',
                      maxLines: 2,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: _tasteController,
                      labelText: 'Taste differences',
                      hintText: 'e.g., Milder tang, slight citrus aroma.',
                      maxLines: 2,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: _textureController,
                      labelText: 'Texture changes',
                      hintText: 'e.g., Soft, airy crumb.',
                      maxLines: 2,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: _observationsController,
                      labelText: 'Other observations',
                      hintText: 'Any extra tips for next time...',
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Section 4: Tags & Favourite
              InfoSectionCard(
                title: 'Tags & Favourite',
                icon: Icons.eco_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final tag in DietaryTag.values)
                          DietaryFilterChip(
                            tag: tag,
                            selected: _selectedTags.contains(tag),
                            onSelected: (_) => setState(() {
                              if (!_selectedTags.remove(tag)) {
                                _selectedTags.add(tag);
                              }
                              _isDirty = true;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(
                        Icons.favorite_rounded,
                        color: _isFavorite
                            ? colorScheme.secondary
                            : colorScheme.onSurfaceVariant,
                      ),
                      title: Text(
                        'Mark card as favourite',
                        style: theme.textTheme.titleSmall,
                      ),
                      value: _isFavorite,
                      onChanged: (value) => setState(() {
                        _isFavorite = value;
                        _isDirty = true;
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
                      label: 'Cancel',
                      variant: AppButtonVariant.outlined,
                      onPressed: _isSaving ? null : _handleCancel,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: _isSaving
                          ? 'Saving...'
                          : _isEditing
                          ? 'Save Changes'
                          : 'Save Card',
                      icon: Icons.check_rounded,
                      isLoading: _isSaving,
                      onPressed: _handleSave,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
