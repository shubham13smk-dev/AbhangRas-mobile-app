import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/library.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'saints_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onOpenTab;
  const HomeScreen({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final lib = context.read<Library>();
    final en = app.english;
    final s = S(en);
    final now = DateTime.now();
    final votd = lib.verseOfTheDay(now);
    final aarti = lib.todaysAarti(now);
    final recent = app.recent.map(lib.song).whereType<Song>().take(3).toList();
    final firstVerse = votd.verses.first.text;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.greeting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: context.pal.muted)),
                  // Keep the name on one line: "AbhangRas" is wider than "अभंगरस" and
                  // shrinks slightly on narrow phones instead of wrapping.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(s.appName,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.w800, color: context.pal.maroon)),
                  ),
                ]),
              ),
              const LangToggle(),
              const ThemeToggleButton(),
              _CircleButton(
                icon: Icons.search,
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const SearchScreen())),
              ),
            ]),
          ),

          // Abhang of the day
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Material(
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => openReader(context, votd),
                child: Ink(
                  padding: const EdgeInsets.all(22),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Brand.maroon, Brand.saffron],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.verseOfDay,
                        style: const TextStyle(fontSize: 13, color: Color(0xD9FFF5E6))),
                    const SizedBox(height: 10),
                    Text(firstVerse,
                        style: TextStyle(
                            fontFamily: 'Tiro',
                            fontSize: 21,
                            height: 1.55,
                            color: const Color(0xFFFFF5E6))),
                    const SizedBox(height: 10),
                    Text('— ${lib.subtitle(votd)}',
                        style: const TextStyle(fontSize: 14, color: Color(0xD9FFF5E6))),
                  ]),
                ),
              ),
            ),
          ),

          // Saints
          SectionHeader(s.saints, action: s.seeAll, onAction: () => onOpenTab(1)),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: lib.abhangSaints.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final saint = lib.abhangSaints[i];
                return GestureDetector(
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => SaintDetailScreen(saintId: saint.id))),
                  child: SizedBox(
                    width: 76,
                    child: Column(children: [
                      SaintAvatar(saint),
                      const SizedBox(height: 6),
                      Text(saint.name.replaceFirst(RegExp(r'^(संत |Sant )'), ''),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: context.pal.text2)),
                    ]),
                  ),
                );
              },
            ),
          ),

          // Today's aarti
          SectionHeader(s.todaysAarti),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Material(
              color: context.pal.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: context.pal.line),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => openReader(context, aarti),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                          color: context.pal.peach, borderRadius: BorderRadius.circular(14)),
                      child: Icon(Icons.local_fire_department, color: context.pal.saffron),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(aarti.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                        Text(aarti.topic,
                            style: TextStyle(fontSize: 13, color: context.pal.muted)),
                      ]),
                    ),
                    Icon(Icons.chevron_right, color: context.pal.muted),
                  ]),
                ),
              ),
            ),
          ),

          // Recently read
          SectionHeader(s.recentlyRead),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(s.nothingRecent, style: TextStyle(color: context.pal.muted)),
            )
          else
            ...recent.map((song) => SongTile(song)),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: context.pal.card,
        shape: CircleBorder(side: BorderSide(color: context.pal.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 44, height: 44, child: Icon(icon, color: context.pal.muted)),
        ),
      );
}
