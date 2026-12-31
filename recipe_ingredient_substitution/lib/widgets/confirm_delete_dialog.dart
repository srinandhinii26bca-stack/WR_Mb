import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/substitution_card_record.dart';
import '../providers/saved_provider.dart';

/// Shows a confirmation dialog before permanently deleting a saved
/// [SubstitutionCardRecord]. Returns `true` if the card was deleted.
Future<bool> confirmAndDeleteSubstitutionCard(
  BuildContext context,
  SubstitutionCardRecord card,
) async {
  final colorScheme = Theme.of(context).colorScheme;
  final subCount = card.substitutes.length;
  final subLabel = subCount == 1 ? '1 substitute' : '$subCount substitutes';

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Icon(
        Icons.delete_forever_outlined,
        color: colorScheme.error,
        size: 32,
      ),
      title: const Text('Delete substitution card?'),
      content: Text(
        'This will permanently remove the saved card for "${card.originalName}" ($subLabel). This action cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return false;

  await context.read<SavedProvider>().deleteSubstitutionCard(card.id);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleted card for "${card.originalName}".')),
    );
  }
  return true;
}
