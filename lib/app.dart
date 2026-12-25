/// The Korda application shell: theme, locale and the three destinations.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/presentation/providers/app_providers.dart';
import 'package:korda/presentation/screens/catalog_and_builder_screen.dart';
import 'package:korda/presentation/screens/goals_and_settings_screen.dart';
import 'package:korda/presentation/screens/session_screen.dart';
import 'package:korda/theme/chameleon_theme.dart';
import 'package:material_ui/material_ui.dart';

/// The locales Korda ships copy for. App copy is hand-localized through
/// [AppStrings]; the `material_ui` delegates below localize the
/// framework's own widgets.
const List<Locale> kordaSupportedLocales = <Locale>[
  Locale('es', 'ES'),
  Locale('en', 'US'),
  Locale('de', 'DE'),
  Locale('fr', 'FR'),
  Locale('it', 'IT'),
  Locale('zh', 'CN'),
];

/// The root widget. Wrapped in a `ProviderScope` by `main.dart`.
class KordaApp extends ConsumerWidget {
  const KordaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeProvider);
    final locale = ref.watch(localeProvider);
    final strings = ref.watch(stringsProvider);

    return MaterialApp(
      title: strings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: locale,
      supportedLocales: kordaSupportedLocales,
      // Without these delegates a non-English `locale` makes every Material
      // widget assert: `No MaterialLocalizations found`.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const HomeShell(),
    );
  }
}

/// Bottom-navigation shell over the three screens.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 1;

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final profile = context.chameleon;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Icon(Icons.circle_outlined, size: 16, color: profile.gold),
            const SizedBox(width: 8),
            Text(strings.appTitle),
          ],
        ),
      ),
      body: IndexedStack(
        index: _index,
        children: <Widget>[
          const CatalogAndBuilderScreen(),
          // The session tab's empty state sends the user to the catalog;
          // as a tab there is no route to pop, so the shell hands the
          // screen its tab switch.
          SessionScreen(onShowCatalog: () => setState(() => _index = 0)),
          const GoalsAndSettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view),
            label: strings.catalogTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.self_improvement_outlined),
            selectedIcon: const Icon(Icons.self_improvement),
            label: strings.sessionTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.flag_outlined),
            selectedIcon: const Icon(Icons.flag),
            label: strings.goalsTitle,
          ),
        ],
      ),
    );
  }
}
