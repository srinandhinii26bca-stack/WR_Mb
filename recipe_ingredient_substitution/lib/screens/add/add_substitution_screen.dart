import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_categories.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/form_validators.dart';
import '../../models/dietary_tag.dart';
import '../../models/ingredient.dart';
import '../../providers/saved_provider.dart';
import '../../widgets/widgets.dart';

class _SubstituteFieldGroup {
  _SubstituteFieldGroup()
    : nameController = TextEditingController(),
      quantityController = TextEditingController();

  final TextEditingController nameController;
  final TextEditingController quantityController;

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
  }
}

class AddSubstitutionScreen extends StatefulWidget {
  const AddSubstitutionScreen({super.key, this.initialIngredient});

  /// Optional original ingredient to prefill when adding substitutes directly
  /// from an ingredient detail view.
  final Ingredient? initialIngredient;

  @override
  State<AddSubstitutionScreen> createState() => _AddSubstitutionScreenState();
}

class _AddSubstitutionScreenState extends State<AddSubstitutionScreen> {
  static const List<String> _categories = AppCategories.all;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ingredientController;
  late final TextEditingController _unitController;
  final _bestForController = TextEditingController();
  final _notesController = TextEditingController();

  final List<_SubstituteFieldGroup> _substituteFields = [
    _SubstituteFieldGroup(),
  ];

  late String _selectedCategory;
  String _confidence = 'High';
  bool _markAsFavorite = true;
  bool _isSaving = false;
  final Set<DietaryTag> _selectedTags = {};

  @override
  void initState() {
    super.initState();
    final prefill = widget.initialIngredient;
    _ingredientController = TextEditingController(text: prefill?.name ?? '');
    _unitController = TextEditingController(
      text: prefill?.defaultUnit ?? '1 cup',
    );
    _selectedCategory =
        (prefill != null && _categories.contains(prefill.category))
        ? prefill.category
        : _categories.first;
  }

  @override
  void dispose() {
    _ingredientController.dispose();
    _unitController.dispose();
    _bestForController.dispose();
    _notesController.dispose();
    for (final group in _substituteFields) {
      group.dispose();
    }
    super.dispose();
  }

  void _addSubstituteRow() {
    setState(() {
      _substituteFields.add(_SubstituteFieldGroup());
    });
  }

  void _removeSubstituteRow(int index) {
    if (_substituteFields.length <= 1) return;
    setState(() {
      final removed = _substituteFields.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    final isFormValid = _formKey.currentState!.validate();
    final hasDuplicates = FormValidators.hasDuplicateNames(
      _substituteFields.map((g) => g.nameController.text),
    );
    if (!isFormValid || hasDuplicates) {
      showAppNotification(
        context,
        hasDuplicates
            ? 'Each substitute ingredient must have a unique name.'
            : 'Please fix the highlighted fields before saving.',
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);
    final savedProvider = context.read<SavedProvider>();

    final substitutes = [
      for (final group in _substituteFields)
        (
          name: group.nameController.text,
          quantity: group.quantityController.text,
        ),
    ];

    final created = await savedProvider.addMultipleCustomSubstitutions(
      ingredientName: _ingredientController.text,
      category: _selectedCategory,
      defaultUnit: _unitController.text,
      substitutes: substitutes,
      bestFor: _bestForController.text,
      notes: _notesController.text,
      dietaryTags: _selectedTags.toList(),
      confidence: _confidence,
      markAsFavorite: _markAsFavorite,
    );

    if (!mounted) return;
    final count = created.length;
    final message = count == 1
        ? 'Added "${created.first.substitution.name}" for ${created.first.ingredientName}.'
        : 'Added $count substitutes for ${created.first.ingredientName}.';
    showAppNotification(context, message);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final substituteCount = _substituteFields.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Substitution')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            InfoSectionCard(
              title: 'Original Ingredient',
              subtitle: 'The ingredient your recipe originally requires.',
              icon: Icons.kitchen_outlined,
              child: Column(
                children: [
                  AppTextField(
                    controller: _ingredientController,
                    labelText: 'Ingredient name',
                    hintText: 'e.g., Heavy Cream',
                    prefixIcon: Icons.kitchen_outlined,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) => FormValidators.validateIngredientName(
                      value,
                      label: 'Ingredient name',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: [
                            for (final category in _categories)
                              DropdownMenuItem(
                                value: category,
                                child: Text(
                                  category,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedCategory = value);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppTextField(
                          controller: _unitController,
                          labelText: 'Base unit',
                          hintText: '1 cup',
                          validator: (value) => FormValidators.validateQuantity(
                            value,
                            isRequired: true,
                            label: 'Base unit',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            InfoSectionCard(
              title: 'Substitutive Ingredients ($substituteCount)',
              subtitle:
                  'Add one or more alternatives. Replacement quantity is optional.',
              icon: Icons.swap_horiz_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < _substituteFields.length; i++) ...[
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
                              if (_substituteFields.length > 1)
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
                            controller: _substituteFields[i].nameController,
                            labelText: 'Substitute name',
                            hintText: 'e.g., Coconut Cream',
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
                            controller: _substituteFields[i].quantityController,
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
                            controller: _substituteFields[i].quantityController,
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
            InfoSectionCard(
              title: 'Usage Tips & Confidence',
              subtitle: 'Shared details applied to the substitutes above.',
              icon: Icons.lightbulb_outline_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    controller: _bestForController,
                    labelText: 'Best for (optional)',
                    hintText: 'e.g., Curries, soups, desserts',
                    prefixIcon: Icons.local_dining_outlined,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: _notesController,
                    labelText: 'Cooking tips / notes (optional)',
                    hintText: 'Any texture or flavor adjustments...',
                    maxLines: 3,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('Match confidence', style: theme.textTheme.titleSmall),
                  const SizedBox(height: AppSpacing.xs),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'High', label: Text('High')),
                        ButtonSegment(value: 'Medium', label: Text('Medium')),
                      ],
                      selected: {_confidence},
                      onSelectionChanged: (selection) =>
                          setState(() => _confidence = selection.first),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            InfoSectionCard(
              title: 'Dietary Tags',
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
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.favorite_rounded,
                      color: _markAsFavorite
                          ? colorScheme.secondary
                          : colorScheme.onSurfaceVariant,
                    ),
                    title: Text(
                      substituteCount == 1
                          ? 'Mark as favourite substitution'
                          : 'Mark all as favourite substitutions',
                      style: theme.textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      'Pin them to your dashboard favourites right away.',
                      style: theme.textTheme.bodySmall,
                    ),
                    value: _markAsFavorite,
                    onChanged: (value) =>
                        setState(() => _markAsFavorite = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: _isSaving
                  ? 'Saving...'
                  : substituteCount == 1
                  ? 'Save Substitution'
                  : 'Save $substituteCount Substitutes',
              icon: Icons.check_rounded,
              isFullWidth: true,
              isLoading: _isSaving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
