import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/library.dart';
import 'screens/aarti_screen.dart';
import 'screens/favourites_screen.dart';
import 'screens/home_screen.dart';
import 'screens/saints_screen.dart';
import 'screens/stotra_screen.dart';
import 'state/app_state.dart';
import 'strings.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = await Future.wait([Library.load(), SharedPreferences.getInstance()]);
  runApp(AbhangRasApp(
    library: results[0] as Library,
    prefs: results[1] as SharedPreferences,
  ));
}

class AbhangRasApp extends StatelessWidget {
  final Library library;
  final SharedPreferences prefs;
  const AbhangRasApp({super.key, required this.library, required this.prefs});

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          Provider<Library>.value(value: library),
          ChangeNotifierProvider(create: (_) => AppState(prefs)),
        ],
        child: Selector<AppState, String>(
          selector: (_, app) => app.themeMode,
          builder: (_, mode, __) => MaterialApp(
            title: 'अभंगरस',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            darkTheme: buildTheme(dark: true),
            themeMode: switch (mode) {
              'light' => ThemeMode.light,
              'dark' => ThemeMode.dark,
              _ => ThemeMode.system,
            },
            home: const HomeShell(),
          ),
        ),
      );
}

/// Bottom-tab shell: मुख्य · अभंग · आरती · स्तोत्रे · आवडते
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  void goTo(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final s = S(context.watch<AppState>().english);
    return Scaffold(
      body: IndexedStack(index: _tab, children: [
        HomeScreen(onOpenTab: goTo),
        const SaintsScreen(),
        const AartiScreen(),
        const StotraScreen(),
        const FavouritesScreen(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: goTo,
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: s.tabHome),
          NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book),
              label: s.tabAbhang),
          NavigationDestination(
              icon: const Icon(Icons.local_fire_department_outlined),
              selectedIcon: const Icon(Icons.local_fire_department),
              label: s.tabAarti),
          NavigationDestination(
              icon: const Icon(Icons.auto_stories_outlined),
              selectedIcon: const Icon(Icons.auto_stories),
              label: s.tabStotra),
          NavigationDestination(
              icon: const Icon(Icons.favorite_border),
              selectedIcon: const Icon(Icons.favorite),
              label: s.tabSaved),
        ],
      ),
    );
  }
}
