import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/library.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _workColors = [
  Color(0xFFFDEBD3),
  Color(0xFFE8E4F7),
  Color(0xFFFBE0E0),
  Color(0xFFE2F0E4),
  Color(0xFFE0ECF7),
  Color(0xFFFBE8D0),
  Color(0xFFF1E4F5),
];

/// "स्तोत्रे" tab: Samarth Ramdas's works (मनाचे श्लोक, करुणाष्टके, मारुती स्तोत्रे …).
class StotraScreen extends StatelessWidget {
  const StotraScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final en = context.watch<AppState>().english;
    final lib = context.read<Library>();
    final s = S(en);
    final works = lib.stotraWorks;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.stotraLibrary,
                      style: TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w800, color: context.pal.maroon)),
                  Text(s.stotraIntro, style: TextStyle(fontSize: 14, color: context.pal.muted)),
                ]),
              ),
              const LangToggle(),
            ]),
          ),
          if (lib.saint('ramdas') case final ramdas?)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: Row(children: [
                SaintAvatar(ramdas, size: 76),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ramdas.name,
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800, color: context.pal.maroon)),
                    Text(ramdas.place, style: TextStyle(fontSize: 14, color: context.pal.brown)),
                  ]),
                ),
              ]),
            ),
          for (var i = 0; i < works.length; i++)
            _WorkCard(works[i], color: _workColors[i % _workColors.length]),
        ],
      ),
    );
  }
}

class _WorkCard extends StatelessWidget {
  final List<Song> parts;
  final Color color;
  const _WorkCard(this.parts, {required this.color});

  @override
  Widget build(BuildContext context) {
    final en = context.watch<AppState>().english;
    final s = S(en);
    final first = parts.first;
    final name = first.work ?? first.title;
    final single = parts.length == 1;
    final count = single ? s.shlokas(first.verses.length) : s.pieces(parts.length);
    // Opening line of the work, shown as a preview.
    final preview = first.verses.first.text.split('\n').first.replaceAll(RegExp(r'[।॥|]+\s*$'), '');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Material(
        color: context.pal.card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18), side: BorderSide(color: context.pal.line)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => single
              ? openReader(context, first)
              : Navigator.of(context).push(MaterialPageRoute(builder: (_) => WorkScreen(parts: parts))),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: context.pal.tile(color), borderRadius: BorderRadius.circular(14)),
                child: Text((first.workMr ?? first.titleMr).characters.first,
                    style: TextStyle(
                        fontFamily: 'Tiro', fontSize: 24, color: context.pal.maroon, height: 1.2)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  Text(preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: 'Tiro', fontSize: 14, color: context.pal.brown)),
                  Text(count, style: TextStyle(fontSize: 13, color: context.pal.muted)),
                ]),
              ),
              Icon(Icons.chevron_right, color: context.pal.muted),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Parts of a multi-part work, e.g. the 14 मारुती स्तोत्रे.
class WorkScreen extends StatelessWidget {
  final List<Song> parts;
  const WorkScreen({super.key, required this.parts});

  @override
  Widget build(BuildContext context) {
    final en = context.watch<AppState>().english;
    final s = S(en);
    return Scaffold(
      appBar: AppBar(
        title: Text(parts.first.work ?? ''),
        actions: const [LangToggle(), SizedBox(width: 12)],
      ),
      body: ListView.builder(
        itemCount: parts.length,
        itemBuilder: (_, i) {
          final p = parts[i];
          return SongTile(
            p,
            leading: NumberBadge(p.number ?? i + 1),
            subtitle: s.shlokas(p.verses.length),
          );
        },
      ),
    );
  }
}
