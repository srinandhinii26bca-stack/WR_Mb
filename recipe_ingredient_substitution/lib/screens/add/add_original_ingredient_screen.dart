import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_categories.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/form_validators.dart';
import '../../models/ingredient.dart';
import '../../providers/saved_provider.dart';
import '../../providers/substitution_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/widgets.dart';

class AddOriginalIngredientScreen extends StatefulWidget {
  const AddOriginalIngredientScreen({super.key});

  @override
  State<AddOriginalIngredientScreen> createState() =>
      _AddOriginalIngredientScreenState();
}

class _AddOriginalIngredientScreenState
    extends State<AddOriginalIngredientScreen> {
  static const List<String> _categories = AppCategories.all;

  static const List<String> _quickQuantities = [
    '1 cup',
    '1/2 cup',
    '1 tbsp',
    '1 tsp',
    '100 g',
    '2 large',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();

  String _selectedCategory = _categories.first;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _save({Ingredient? openMatched}) async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);
    final entry = await context.read<SavedProvider>().addOriginalIngredient(
      name: _nameController.text,
      category: _selectedCategory,
      quantity: _quantityController.text,
    );

    if (!mounted) return;
    final quantityNote = entry.hasQuantity ? ' (${entry.quantity})' : '';
    showAppNotification(
      context,
      'Added missing ingredient: ${entry.name}$quantityNote.',
    );

    if (openMatched != null) {
      Navigator.of(context).pushReplacementNamed(
        AppRoutes.ingredientDetail,
        arguments: openMatched,
      );
      return;
    }

    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final matchedIngredient = context
        .watch<SubstitutionProvider>()
        .findMatchingIngredient(_nameController.text);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Original Ingredient')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            InfoSectionCard(
              title: 'Missing Ingredient Details',
              subtitle:
                  'Enter the ingredient your recipe calls for so you can track it or find a swap.',
              icon: Icons.kitchen_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    controller: _nameController,
                    labelText: 'Ingredient name',
                    hintText: 'e.g., Buttermilk, Brown Sugar, Egg',
                    prefixIcon: Icons.restaurant_outlined,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      final existingNames = context
                          .read<SavedProvider>()
                          .originalIngredients
                          .map((entry) => entry.name);
                      return FormValidators.validateIngredientName(
                        value,
                        label: 'Ingredient name',
                        existingNames: existingNames,
                        duplicateMessage:
                            '"${value?.trim()}" is already in your missing ingredients list.',
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: [
                      for (final category in _categories)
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
                        setState(() => _selectedCategory = value);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _quantityController,
                    labelText: 'Quantity (optional)',
                    hintText: 'e.g., 1 cup, 2 tbsp, 200 g',
                    prefixIcon: Icons.scale_outlined,
                    textInputAction: TextInputAction.done,
                    validator: (value) => FormValidators.validateQuantity(
                      value,
                      label: 'Quantity',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  Text('Quick amounts', style: theme.textTheme.bodySmall),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final amount in _quickQuantities)
                        ActionChip(
                          label: Text(amount),
                          onPressed: () {
                            _quantityController.text = amount;
                            _quantityController.selection =
                                TextSelection.collapsed(offset: amount.length);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (matchedIngredient != null) ...[
              const SizedBox(height: AppSpacing.md),
              Card(
                color: colorScheme.primaryContainer.withValues(alpha: 0.55),
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Substitutes available!',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${matchedIngredient.substitutions.length} option(s) found for ${matchedIngredient.name}.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                      CategoryLabel.forCategory(matchedIngredient.category),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: matchedIngredient != null
                  ? 'Save & View Substitutes'
                  : 'Save Missing Ingredient',
              icon: matchedIngredient != null
                  ? Icons.swap_horiz_rounded
                  : Icons.check_rounded,
              isFullWidth: true,
              isLoading: _isSaving,
              onPressed: () => _save(openMatched: matchedIngredient),
            ),
            if (matchedIngredient != null) ...[
              const SizedBox(height: AppSpacing.xs),
              AppButton(
                label: 'Save Only',
                variant: AppButtonVariant.outlined,
                isFullWidth: true,
                onPressed: _isSaving ? null : () => _save(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
