import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/dietary_tag.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/saved_provider.dart';
import '../../providers/substitution_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final substitutionProvider = context.watch<SubstitutionProvider>();
    final savedProvider = context.watch<SavedProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settingsTitle)),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          InfoSectionCard(
            title: 'Appearance',
            subtitle: 'Choose how the app looks during cooking prep.',
            icon: Icons.palette_outlined,
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_outlined, size: 16),
                    label: Text('System'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined, size: 16),
                    label: Text('Light'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined, size: 16),
                    label: Text('Dark'),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (selection) =>
                    settings.setThemeMode(selection.first),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InfoSectionCard(
            title: 'Dietary Preferences',
            subtitle: 'Saved locally for quick kitchen reference.',
            icon: Icons.eco_outlined,
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final tag in DietaryTag.values)
                  DietaryFilterChip(
                    tag: tag,
                    selected: settings.defaultDietaryTags.contains(tag),
                    onSelected: (_) => settings.toggleDefaultDietaryTag(tag),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Icon(
                      Icons.offline_pin_outlined,
                      color: colorScheme.onPrimaryContainer,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    'Local SQLite Database',
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    '${substitutionProvider.ingredients.length} guides  •  ${savedProvider.substitutionCards.length} saved cards offline',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const Divider(indent: 72),
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Icon(
                      Icons.backup_outlined,
                      color: colorScheme.onPrimaryContainer,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    'Backup & Export',
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    'Export JSON or CSV, and restore saved records',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.backupRestore),
                ),
                const Divider(indent: 72),
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: colorScheme.onSecondaryContainer,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    'Clear Recent History',
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    '${savedProvider.history.length} recent lookups stored',
                    style: theme.textTheme.bodySmall,
                  ),
                  onTap: savedProvider.history.isEmpty
                      ? null
                      : () async {
                          await savedProvider.clearHistory();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Recent lookup history cleared.'),
                              ),
                            );
                          }
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: ListTile(
              leading: const AppLogo(size: 40),
              title: Text(
                AppConstants.appName,
                style: theme.textTheme.titleSmall,
              ),
              subtitle: Text(
                'Version 1.0.0  •  Android Offline Edition',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
