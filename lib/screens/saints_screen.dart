import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/library.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'search_screen.dart';
import 'sources_screen.dart';

/// "अभंग" tab: list of saints.
class SaintsScreen extends StatelessWidget {
  const SaintsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final en = context.watch<AppState>().english;
    final lib = context.read<Library>();
    final s = S(en);
    return SafeArea(
      child: ListView(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Row(children: [
            Expanded(
              child: Text(s.abhangLibrary,
                  style: TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w800, color: context.pal.maroon)),
            ),
            const LangToggle(),
            IconButton(
              tooltip: s.sources,
              icon: Icon(Icons.info_outline, color: context.pal.muted),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const SourcesScreen())),
            ),
          ]),
        ),
        const Padding(padding: EdgeInsets.fromLTRB(20, 10, 20, 8), child: SearchField()),
        for (final saint in lib.abhangSaints)
          InkWell(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => SaintDetailScreen(saintId: saint.id))),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration:
                  BoxDecoration(border: Border(bottom: BorderSide(color: context.pal.line))),
              child: Row(children: [
                SaintAvatar(saint, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(saint.name,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    Text(saint.place,
                        style: TextStyle(fontSize: 13, color: context.pal.brown)),
                    Text(s.abhangCount(lib.countFor(saint.id)),
                        style: TextStyle(fontSize: 13, color: context.pal.muted)),
                  ]),
                ),
                Icon(Icons.chevron_right, color: context.pal.muted),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// One saint's abhangs with topic filters.
class SaintDetailScreen extends StatefulWidget {
  final String saintId;
  const SaintDetailScreen({super.key, required this.saintId});
  @override
  State<SaintDetailScreen> createState() => _SaintDetailScreenState();
}

class _SaintDetailScreenState extends State<SaintDetailScreen> {
  String? _topic; // null = all

  @override
  Widget build(BuildContext context) {
    final en = context.watch<AppState>().english;
    final lib = context.read<Library>();
    final s = S(en);
    final saint = lib.saint(widget.saintId)!;
    final all = lib.abhangsBy(saint.id);
    final topics = {for (final a in all) if (a.topicMr.isNotEmpty) a.topic}.toList();
    final shown = _topic == null ? all : all.where((a) => a.topic == _topic).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.abhangLibrary),
        actions: const [LangToggle(), SizedBox(width: 12)],
      ),
      // Lazy list: a saint can have thousands of abhangs.
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(children: [
            SaintAvatar(saint, size: 76),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(saint.name,
                    style: TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800, color: context.pal.maroon)),
                Text(saint.place, style: TextStyle(fontSize: 14, color: context.pal.brown)),
                Text(s.abhangCount(all.length),
                    style: TextStyle(fontSize: 13, color: context.pal.muted)),
              ]),
            ),
          ]),
        ),
        if (topics.isNotEmpty)
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                Pill(s.all, selected: _topic == null, onTap: () => setState(() => _topic = null)),
                for (final t in topics)
                  Pill(t, selected: _topic == t, onTap: () => setState(() => _topic = t)),
              ],
            ),
          ),
        const SizedBox(height: 6),
        ])),
        SliverList.builder(
          itemCount: shown.length,
          itemBuilder: (_, i) {
            final a = shown[i];
            return SongTile(
              a,
              leading: a.number == null ? null : NumberBadge(a.number!),
              subtitle: [
                if (a.topicMr.isNotEmpty) a.topic,
                s.verses(a.verses.length),
              ].join(' · '),
            );
          },
        ),
      ]),
    );
  }
}
