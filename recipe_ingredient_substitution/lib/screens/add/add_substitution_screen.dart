import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/dietary_tag.dart';
import '../../providers/saved_provider.dart';
import '../../widgets/dietary_filter_chip.dart';

class AddSubstitutionScreen extends StatefulWidget {
  const AddSubstitutionScreen({super.key});

  @override
  State<AddSubstitutionScreen> createState() => _AddSubstitutionScreenState();
}

class _AddSubstitutionScreenState extends State<AddSubstitutionScreen> {
  static const List<String> _categories = [
    'Dairy',
    'Baking',
    'Grains & Flour',
    'Fats & Oils',
    'Sweeteners',
    'Spices & Herbs',
    'Protein',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  final _ingredientController = TextEditingController();
  final _unitController = TextEditingController(text: '1 cup');
  final _substituteController = TextEditingController();
  final _ratioController = TextEditingController();
  final _bestForController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedCategory = _categories.first;
  String _confidence = 'High';
  bool _markAsFavorite = true;
  bool _isSaving = false;
  final Set<DietaryTag> _selectedTags = {};

  @override
  void dispose() {
    _ingredientController.dispose();
    _unitController.dispose();
    _substituteController.dispose();
    _ratioController.dispose();
    _bestForController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);
    final savedProvider = context.read<SavedProvider>();

    final item = await savedProvider.addCustomSubstitution(
      ingredientName: _ingredientController.text,
      category: _selectedCategory,
      defaultUnit: _unitController.text,
      substituteName: _substituteController.text,
      ratio: _ratioController.text,
      bestFor: _bestForController.text,
      notes: _notesController.text,
      dietaryTags: _selectedTags.toList(),
      confidence: _confidence,
    );

    if (_markAsFavorite) {
      await savedProvider.toggleFavoriteSubstitution(
        ingredientId: item.ingredientId,
        substitutionId: item.substitution.id,
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added "${item.substitution.name}" for ${item.ingredientName}.',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Substitution')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Original Ingredient',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _ingredientController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Ingredient name',
                        hintText: 'e.g., Heavy Cream',
                        prefixIcon: Icon(Icons.kitchen_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter an ingredient name.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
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
                          child: TextFormField(
                            controller: _unitController,
                            decoration: const InputDecoration(
                              labelText: 'Base unit',
                              hintText: '1 cup',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter unit.';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Substitute Details',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _substituteController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Substitute name',
                        hintText: 'e.g., Coconut Cream',
                        prefixIcon: Icon(Icons.swap_horiz_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a substitute name.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _ratioController,
                      decoration: const InputDecoration(
                        labelText: 'Replacement ratio',
                        hintText: 'e.g., 1 cup chilled coconut cream',
                        prefixIcon: Icon(Icons.scale_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a replacement ratio.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _bestForController,
                      decoration: const InputDecoration(
                        labelText: 'Best for (optional)',
                        hintText: 'e.g., Curries, soups, desserts',
                        prefixIcon: Icon(Icons.local_dining_outlined),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Cooking tips / notes (optional)',
                        hintText: 'Any texture or flavor adjustments...',
                        alignLabelWithHint: true,
                      ),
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
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dietary Tags', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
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
                        'Mark as favourite substitution',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        'Pin it to your dashboard favourites right away.',
                        style: theme.textTheme.bodySmall,
                      ),
                      value: _markAsFavorite,
                      onChanged: (value) =>
                          setState(() => _markAsFavorite = value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: _isSaving ? null : _submit,
              icon: const Icon(Icons.check_rounded),
              label: Text(_isSaving ? 'Saving...' : 'Save Substitution'),
            ),
          ],
        ),
      ),
    );
  }
}
