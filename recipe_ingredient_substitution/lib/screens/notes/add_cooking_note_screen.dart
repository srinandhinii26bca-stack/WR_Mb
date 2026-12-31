import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/cooking_note.dart';
import '../../providers/saved_provider.dart';
import '../../widgets/widgets.dart';

class CookingNoteRouteArgs {
  const CookingNoteRouteArgs({
    this.existingNote,
    this.ingredientId = '',
    this.ingredientName = '',
    this.substitutionName = '',
  });

  final CookingNote? existingNote;
  final String ingredientId;
  final String ingredientName;
  final String substitutionName;
}

class AddCookingNoteScreen extends StatefulWidget {
  const AddCookingNoteScreen({super.key, this.args});

  final CookingNoteRouteArgs? args;

  @override
  State<AddCookingNoteScreen> createState() => _AddCookingNoteScreenState();
}

class _AddCookingNoteScreenState extends State<AddCookingNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ingredientController;
  late final TextEditingController _substituteController;
  late final TextEditingController _experienceController;
  late final TextEditingController _prepController;
  late final TextEditingController _tasteController;
  late final TextEditingController _textureController;
  late final TextEditingController _observationsController;

  int? _rating;
  bool _isSaving = false;

  bool get _isEditing => widget.args?.existingNote != null;

  @override
  void initState() {
    super.initState();
    final note = widget.args?.existingNote;
    _ingredientController = TextEditingController(
      text: note?.ingredientName ?? widget.args?.ingredientName ?? '',
    );
    _substituteController = TextEditingController(
      text: note?.substitutionName ?? widget.args?.substitutionName ?? '',
    );
    _experienceController = TextEditingController(text: note?.experience ?? '');
    _prepController = TextEditingController(
      text: note?.preparationInstructions ?? '',
    );
    _tasteController = TextEditingController(text: note?.tasteDifference ?? '');
    _textureController = TextEditingController(
      text: note?.textureChanges ?? '',
    );
    _observationsController = TextEditingController(
      text: note?.otherObservations ?? '',
    );
    _rating = note?.rating;
  }

  @override
  void dispose() {
    _ingredientController.dispose();
    _substituteController.dispose();
    _experienceController.dispose();
    _prepController.dispose();
    _tasteController.dispose();
    _textureController.dispose();
    _observationsController.dispose();
    super.dispose();
  }

  bool get _hasAnyNoteText =>
      _experienceController.text.trim().isNotEmpty ||
      _prepController.text.trim().isNotEmpty ||
      _tasteController.text.trim().isNotEmpty ||
      _textureController.text.trim().isNotEmpty ||
      _observationsController.text.trim().isNotEmpty;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    if (!_hasAnyNoteText) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please fill in at least one cooking note observation.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final savedProvider = context.read<SavedProvider>();
    final note = await savedProvider.saveCookingNote(
      existingId: widget.args?.existingNote?.id,
      ingredientId:
          widget.args?.existingNote?.ingredientId ??
          widget.args?.ingredientId ??
          '',
      ingredientName: _ingredientController.text,
      substitutionName: _substituteController.text,
      experience: _experienceController.text,
      preparationInstructions: _prepController.text,
      tasteDifference: _tasteController.text,
      textureChanges: _textureController.text,
      otherObservations: _observationsController.text,
      rating: _rating,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? 'Updated cooking note for ${note.ingredientName}.'
              : 'Saved cooking note for ${note.ingredientName}.',
        ),
      ),
    );
    Navigator.of(context).pop(note);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Cooking Note' : 'Add Cooking Note'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            InfoSectionCard(
              title: 'Recipe & Swap Context',
              subtitle: 'Link this observation to an ingredient you cooked.',
              icon: Icons.kitchen_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    controller: _ingredientController,
                    labelText: 'Ingredient name',
                    hintText: 'e.g., Buttermilk',
                    prefixIcon: Icons.restaurant_outlined,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter an ingredient name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: _substituteController,
                    labelText: 'Substitute used (optional)',
                    hintText: 'e.g., Milk + Lemon Juice',
                    prefixIcon: Icons.swap_horiz_rounded,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'How well did it turn out? (optional)',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      for (var star = 1; star <= 5; star++)
                        IconButton(
                          tooltip: 'Rate $star of 5',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() {
                            _rating = _rating == star ? null : star;
                          }),
                          icon: Icon(
                            (_rating ?? 0) >= star
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: (_rating ?? 0) >= star
                                ? AppColors.saffron
                                : theme.colorScheme.outline,
                            size: 28,
                          ),
                        ),
                      if (_rating != null) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Text('$_rating / 5', style: theme.textTheme.labelLarge),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            InfoSectionCard(
              title: 'Cooking Observations',
              subtitle:
                  'Fill in whichever details help you remember the result.',
              icon: Icons.edit_note_rounded,
              child: Column(
                children: [
                  AppTextField(
                    controller: _experienceController,
                    labelText: 'Personal cooking experience',
                    hintText:
                        'e.g., Worked great in Sunday pancakes for the whole family.',
                    maxLines: 3,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: _prepController,
                    labelText: 'Preparation instructions',
                    hintText:
                        'e.g., Let milk and lemon sit for 8 minutes before mixing.',
                    maxLines: 3,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: _tasteController,
                    labelText: 'Taste differences',
                    hintText:
                        'e.g., Slightly milder tang than real buttermilk.',
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: _textureController,
                    labelText: 'Texture changes',
                    hintText: 'e.g., Fluffy crumb, stayed moist the next day.',
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: _observationsController,
                    labelText: 'Other useful observations',
                    hintText:
                        'e.g., Reduce oven temp by 10°C for darker browning.',
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: _isSaving
                  ? 'Saving...'
                  : _isEditing
                  ? 'Update Cooking Note'
                  : 'Save Cooking Note',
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
