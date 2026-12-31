import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/ratio_formatter.dart';
import '../../providers/saved_provider.dart';
import '../../services/backup_service.dart';
import '../../widgets/widgets.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final BackupService _backupService = const BackupService();

  List<LocalBackupFile> _files = const [];
  bool _isLoadingFiles = true;
  bool _isBusy = false;
  bool _replaceOnRestore = false;

  @override
  void initState() {
    super.initState();
    _refreshFiles();
  }

  Future<void> _refreshFiles() async {
    setState(() => _isLoadingFiles = true);
    try {
      final list = await _backupService.listBackupFiles();
      if (mounted) setState(() => _files = list);
    } catch (_) {
      if (mounted) setState(() => _files = const []);
    } finally {
      if (mounted) setState(() => _isLoadingFiles = false);
    }
  }

  String _buildCurrentJson(SavedProvider saved) {
    return _backupService.exportToJson(
      substitutionCards: saved.substitutionCards,
      originalIngredients: saved.originalIngredients,
      cookingNotes: saved.cookingNotes,
      customSubstitutions: saved.customSubstitutions,
      favoriteIngredientIds: saved.favoriteIds,
      favoriteSubstitutionKeys: saved.favoriteSubstitutionKeys,
    );
  }

  Future<void> _exportJson() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final saved = context.read<SavedProvider>();
      final content = _buildCurrentJson(saved);
      final file = await _backupService.saveExportFile(
        content: content,
        extension: 'json',
      );
      await _refreshFiles();
      if (!mounted) return;
      showAppNotification(
        context,
        'JSON backup saved: ${file.uri.pathSegments.last}',
      );
    } catch (error) {
      if (!mounted) return;
      showAppNotification(context, 'Export failed: $error', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _exportCsv() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final saved = context.read<SavedProvider>();
      final content = _backupService.exportToCsv(
        substitutionCards: saved.substitutionCards,
      );
      final file = await _backupService.saveExportFile(
        content: content,
        extension: 'csv',
      );
      await _refreshFiles();
      if (!mounted) return;
      showAppNotification(
        context,
        'CSV export saved: ${file.uri.pathSegments.last}',
      );
    } catch (error) {
      if (!mounted) return;
      showAppNotification(context, 'CSV export failed: $error', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _copyJsonToClipboard() async {
    final saved = context.read<SavedProvider>();
    final content = _buildCurrentJson(saved);
    await Clipboard.setData(ClipboardData(text: content));
    if (!mounted) return;
    showAppNotification(
      context,
      'Backup JSON copied to clipboard for safe keeping.',
    );
  }

  Future<bool> _confirmReplaceIfNeeded(BackupPayload payload) async {
    if (!_replaceOnRestore) return true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: Theme.of(dialogContext).colorScheme.error,
          size: 32,
        ),
        title: const Text('Replace all existing data?'),
        content: Text(
          'This will clear your current saved records and restore ${payload.totalItemCount} item(s) from the backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _restorePayload(BackupPayload payload) async {
    if (!await _confirmReplaceIfNeeded(payload) || !mounted) return;
    setState(() => _isBusy = true);
    try {
      await context.read<SavedProvider>().restoreFromBackup(
        payload,
        replaceExisting: _replaceOnRestore,
      );
      if (!mounted) return;
      showAppNotification(
        context,
        'Restored ${payload.substitutionCards.length} card(s), ${payload.originalIngredients.length} missing ingredient(s), and ${payload.cookingNotes.length} note(s).',
      );
    } catch (error) {
      if (!mounted) return;
      showAppNotification(context, 'Restore failed: $error', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _restoreFromFile(LocalBackupFile backupFile) async {
    try {
      final payload = await _backupService.loadBackupFromFile(backupFile.file);
      await _restorePayload(payload);
    } on BackupFormatException catch (error) {
      if (!mounted) return;
      showAppNotification(context, error.message, isError: true);
    } catch (error) {
      if (!mounted) return;
      showAppNotification(
        context,
        'Could not read backup file: $error',
        isError: true,
      );
    }
  }

  Future<void> _openPasteRestoreDialog() async {
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore from JSON'),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: 'Paste your Recipe Ingredient Substitution JSON here...',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (raw == null || !mounted) return;
    try {
      final payload = _backupService.parseBackupJson(raw);
      await _restorePayload(payload);
    } on BackupFormatException catch (error) {
      if (!mounted) return;
      showAppNotification(context, error.message, isError: true);
    }
  }

  Future<void> _deleteBackupFile(LocalBackupFile backupFile) async {
    try {
      await backupFile.file.delete();
      await _refreshFiles();
      if (!mounted) return;
      showAppNotification(context, 'Deleted ${backupFile.fileName}.');
    } catch (error) {
      if (!mounted) return;
      showAppNotification(
        context,
        'Could not delete file: $error',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final saved = context.watch<SavedProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Export')),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          InfoSectionCard(
            title: 'Your Saved Reference Data',
            subtitle: 'Everything included when creating a backup.',
            icon: Icons.inventory_2_outlined,
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                CategoryLabel(
                  label: '${saved.substitutionCards.length} Cards',
                  icon: Icons.style_outlined,
                  color: colorScheme.onPrimaryContainer,
                  backgroundColor: colorScheme.primaryContainer,
                ),
                CategoryLabel(
                  label: '${saved.originalIngredients.length} Missing',
                  icon: Icons.kitchen_outlined,
                ),
                CategoryLabel(
                  label: '${saved.cookingNotes.length} Notes',
                  icon: Icons.edit_note_rounded,
                ),
                CategoryLabel(
                  label: '${saved.customSubstitutions.length} Custom Swaps',
                  icon: Icons.swap_horiz_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InfoSectionCard(
            title: 'Export Data',
            subtitle:
                'Save your substitution records as a JSON backup or spreadsheet CSV file.',
            icon: Icons.download_rounded,
            child: Column(
              children: [
                AppButton(
                  label: 'Export JSON Backup',
                  icon: Icons.data_object_rounded,
                  isFullWidth: true,
                  isLoading: _isBusy,
                  onPressed: _exportJson,
                ),
                const SizedBox(height: AppSpacing.xs),
                AppButton(
                  label: 'Export CSV Spreadsheet',
                  icon: Icons.table_chart_outlined,
                  variant: AppButtonVariant.tonal,
                  isFullWidth: true,
                  onPressed: _isBusy ? null : _exportCsv,
                ),
                const SizedBox(height: AppSpacing.xs),
                AppButton(
                  label: 'Copy JSON to Clipboard',
                  icon: Icons.copy_rounded,
                  variant: AppButtonVariant.outlined,
                  isFullWidth: true,
                  onPressed: _isBusy ? null : _copyJsonToClipboard,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InfoSectionCard(
            title: 'Restore from Backup',
            subtitle:
                'Restore a previously saved JSON backup from local storage or clipboard.',
            icon: Icons.restore_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Replace existing records',
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    _replaceOnRestore
                        ? 'Clears current data before restoring.'
                        : 'Merges backup items with your existing records.',
                    style: theme.textTheme.bodySmall,
                  ),
                  value: _replaceOnRestore,
                  onChanged: (value) =>
                      setState(() => _replaceOnRestore = value),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppButton(
                  label: 'Paste JSON Backup',
                  icon: Icons.content_paste_go_rounded,
                  variant: AppButtonVariant.tonal,
                  isFullWidth: true,
                  onPressed: _isBusy ? null : _openPasteRestoreDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(
            title: 'Saved Local Files',
            subtitle: 'Stored offline inside your app backups folder.',
            count: _files.length,
            actionLabel: 'Refresh',
            onAction: _refreshFiles,
          ),
          const SizedBox(height: AppSpacing.xs),
          if (_isLoadingFiles)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_files.isEmpty)
            const Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Text(
                  'No local export files yet. Export a JSON backup or CSV spreadsheet above.',
                ),
              ),
            )
          else
            for (final backupFile in _files)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                child: Card(
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: backupFile.fileName.endsWith('.json')
                            ? colorScheme.primaryContainer
                            : colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                      ),
                      child: Icon(
                        backupFile.fileName.endsWith('.json')
                            ? Icons.data_object_rounded
                            : Icons.table_chart_outlined,
                        size: 20,
                        color: backupFile.fileName.endsWith('.json')
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSecondaryContainer,
                      ),
                    ),
                    title: Text(
                      backupFile.fileName,
                      style: theme.textTheme.labelLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${backupFile.formattedSize}  •  ${RatioFormatter.formatTimestamp(backupFile.modifiedAt)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (backupFile.fileName.endsWith('.json'))
                          TextButton(
                            onPressed: _isBusy
                                ? null
                                : () => _restoreFromFile(backupFile),
                            child: const Text('Restore'),
                          ),
                        IconButton(
                          tooltip: 'Delete backup file',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: colorScheme.error,
                          ),
                          onPressed: () => _deleteBackupFile(backupFile),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
