import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'providers/app_settings_provider.dart';
import 'routes/app_routes.dart';
import 'screens/home/home_screen.dart';
import 'screens/my_substitutions/my_substitutions_screen.dart';
import 'screens/saved/saved_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'widgets/app_bottom_nav.dart';

class RecipeSubstitutionApp extends StatelessWidget {
  const RecipeSubstitutionApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<AppSettingsProvider>().themeMode;

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      home: const _AppShell(),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  static const Duration _pageTransitionDuration = Duration(milliseconds: 280);

  late final PageController _pageController;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
    _pageController.animateToPage(
      index,
      duration: _pageTransitionDuration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          if (_selectedIndex != index) {
            setState(() => _selectedIndex = index);
          }
        },
        children: [
          HomeScreen(
            key: const PageStorageKey<String>('home_tab'),
            onOpenSearch: () => _goToTab(1),
          ),
          const MySubstitutionsScreen(
            key: PageStorageKey<String>('my_substitutions_tab'),
          ),
          SavedScreen(
            key: const PageStorageKey<String>('favourites_tab'),
            onBrowseSubstitutions: () => _goToTab(1),
          ),
          const SettingsScreen(key: PageStorageKey<String>('settings_tab')),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _goToTab,
      ),
    );
  }
}
