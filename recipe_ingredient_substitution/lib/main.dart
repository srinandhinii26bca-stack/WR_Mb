import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'providers/app_settings_provider.dart';
import 'providers/saved_provider.dart';
import 'providers/substitution_provider.dart';
import 'services/database_helper.dart';
import 'services/local_storage_service.dart';
import 'services/substitution_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final storage = LocalStorageService(prefs);
  final database = DatabaseHelper.instance;
  final savedProvider = SavedProvider(storage, database: database);
  await savedProvider.loadFromDatabase();

  const repository = SubstitutionRepository();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettingsProvider(storage)),
        ChangeNotifierProvider.value(value: savedProvider),
        ChangeNotifierProxyProvider<SavedProvider, SubstitutionProvider>(
          create: (context) => SubstitutionProvider(repository)
            ..syncCustomSubstitutions(
              context.read<SavedProvider>().customSubstitutions,
            )
            ..initialize(),
          update: (_, saved, subs) {
            final provider = subs ?? SubstitutionProvider(repository);
            provider.syncCustomSubstitutions(saved.customSubstitutions);
            return provider;
          },
        ),
      ],
      child: const RecipeSubstitutionApp(),
    ),
  );
}
