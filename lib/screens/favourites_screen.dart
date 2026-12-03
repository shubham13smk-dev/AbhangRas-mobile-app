import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/library.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'reader_screen.dart' show ReaderScreen, askPlaylistName, verseNumber;

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});
  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  int _filter = 0; // 0 all, 1 abhang, 2 aarti

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final lib = context.read<Library>();
    final s = S(app.english);
    final favs = app.favourites.map(lib.song).whereType<Song>().toList();
    final savedVerses = <(Song, int)>[
      for (final key in app.verseFavourites)
        if (key.split('#') case [final id, final idx])
          if ((lib.song(id), int.tryParse(idx)) case (final Song song?, final int i?))
            if (i < song.verses.length) (song, i),
    ];
    final nAb = favs.where((f) => f.isAbhang).length;
    final nAr = favs.where((f) => f.isAarti).length;
    final filtered = switch (_filter) {
      1 => favs.where((f) => f.isAbhang).toList(),
      2 => favs.where((f) => f.isAarti).toList(),
      _ => favs,
    };

    return SafeArea(
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
              child: Row(children: [
                Expanded(
                  child: Text(s.tabSaved,
                      style: TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w800, color: context.pal.maroon)),
                ),
                const LangToggle(),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Segmented(
                labels: [
                  '${s.all} · ${s.num(favs.length)}',
                  '${s.abhang} · ${s.num(nAb)}',
                  '${s.tabAarti} · ${s.num(nAr)}',
                ],
                index: _filter,
                onChanged: (i) => setState(() => _filter = i),
              ),
            ),
            SectionHeader(s.playlists),
            SizedBox(
              height: 104,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (var i = 0; i < app.playlists.length; i++)
                    _PlaylistCard(app.playlists[i], i),
                  GestureDetector(
                    onTap: () async {
                      final name = await askPlaylistName(context);
                      if (name != null && name.trim().isNotEmpty) app.createPlaylist(name);
                    },
                    child: Container(
                      width: 64,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: context.pal.line, width: 2),
                      ),
                      child: Icon(Icons.add, color: context.pal.saffron, size: 28),
                    ),
                  ),
                ],
              ),
            ),
            SectionHeader(s.saved),
          ]),
        ),
        if (filtered.isEmpty)
          SliverToBoxAdapter(child: EmptyNote(s.noFavourites))
        else
          SliverReorderableList(
            itemCount: filtered.length,
            // Reorder only applies to the unfiltered list.
            onReorderItem: (a, b) {
              if (_filter == 0) app.reorderFavourites(a, b);
            },
            itemBuilder: (ctx, i) {
              final song = filtered[i];
              return Material(
                key: ValueKey(song.id),
                color: context.pal.cream,
                child: SongTile(
                  song,
                  leading: _filter == 0
                      ? ReorderableDragStartListener(
                          index: i,
                          child: Icon(Icons.drag_handle, color: context.pal.line),
                        )
                      : null,
                  trailing: IconButton(
                    icon: Icon(Icons.favorite, color: context.pal.saffron, size: 20),
                    onPressed: () => app.toggleFavourite(song.id),
                  ),
                ),
              );
            },
          ),
        // Saved shlokas / charans (bookmarked from the reader).
        if (savedVerses.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionHeader(s.savedVerses)),
          SliverList.builder(
            itemCount: savedVerses.length,
            itemBuilder: (ctx, i) {
              final (song, index) = savedVerses[i];
              final p = context.pal;
              final label = verseNumber(song, index) == null
                  ? s.refrain
                  : (song.isStotra ? s.verseN : s.charanN)(verseNumber(song, index)!);
              return InkWell(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ReaderScreen(songId: song.id, initialVerse: index))),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.line))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.bookmark, color: p.gold, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(song.verses[index].text.split('\n').take(2).join('\n'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontFamily: 'Tiro', fontSize: 16, height: 1.5, color: p.ink)),
                        Text('${song.title} · $label', style: TextStyle(fontSize: 13, color: p.muted)),
                      ]),
                    ),
                    IconButton(
                      tooltip: s.unsaveVerse,
                      icon: Icon(Icons.close, size: 18, color: p.muted),
                      onPressed: () => app.toggleVerseFavourite(song.id, index),
                    ),
                  ]),
                ),
              );
            },
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ]),
    );
  }
}

const _gradients = [
  [Brand.maroon, Brand.saffron],
  [Color(0xFF8A5A00), Color(0xFFD99A1E)],
  [Color(0xFF3F3A7A), Color(0xFF7A6FD0)],
  [Color(0xFF1F5E4A), Color(0xFF3FA37E)],
];

class _PlaylistCard extends StatelessWidget {
  final Playlist p;
  final int i;
  const _PlaylistCard(this.p, this.i);

  @override
  Widget build(BuildContext context) {
    final s = S(context.watch<AppState>().english);
    return GestureDetector(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => PlaylistScreen(playlistId: p.id))),
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(colors: _gradients[i % _gradients.length]),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.playlists, style: const TextStyle(fontSize: 12, color: Color(0xFFFFE7CC))),
          Text(p.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFFFFF5E6))),
          const Spacer(),
          Text(s.items(p.songIds.length),
              style: const TextStyle(fontSize: 12, color: Color(0xFFFFE7CC))),
        ]),
      ),
    );
  }
}

class PlaylistScreen extends StatelessWidget {
  final String playlistId;
  const PlaylistScreen({super.key, required this.playlistId});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final lib = context.read<Library>();
    final s = S(app.english);
    final p = app.playlists.where((p) => p.id == playlistId).firstOrNull;
    if (p == null) return const Scaffold();
    final songs = p.songIds.map(lib.song).whereType<Song>().toList();
    return Scaffold(
      appBar: AppBar(title: Text(p.name), actions: [
        IconButton(
          tooltip: s.delete,
          icon: const Icon(Icons.delete_outline),
          onPressed: () {
            Navigator.pop(context);
            app.deletePlaylist(p.id);
          },
        ),
      ]),
      body: songs.isEmpty
          ? EmptyNote(s.emptyPlaylist)
          : ListView(children: [
              for (var i = 0; i < songs.length; i++)
                SongTile(songs[i], leading: NumberBadge(i + 1)),
            ]),
    );
  }
}
