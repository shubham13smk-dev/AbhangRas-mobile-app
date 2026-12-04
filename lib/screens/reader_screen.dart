import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/library.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/report_mistake.dart';
import 'presentation_screen.dart';

/// Lyrics reader with separate text / अर्थ tabs. Keeps the screen on while open.
///
/// Stotras (मनाचे श्लोक etc.) are shown as numbered cards, one per shloka, each with
/// its own actions. Abhangs and aartis flow as text; long-press a charan for the same actions.
class ReaderScreen extends StatefulWidget {
  final String songId;

  /// Verse index to scroll to on open (e.g. from a saved shloka).
  final int? initialVerse;
  const ReaderScreen({super.key, required this.songId, this.initialVerse});
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  int _tab = 0;
  final _scroll = ItemScrollController();

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppState>().markRead(widget.songId);
    });
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  void _present(Song song, [int index = 0]) => Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => PresentationScreen(songId: song.id, initialIndex: index)));

  Future<void> _jump(Song song) async {
    final s = S(context.read<AppState>().english);
    final numbers = [for (var i = 0; i < song.verses.length; i++) verseNumber(song, i)];
    final max = numbers.whereType<int>().fold(0, (a, b) => b > a ? b : a);
    final ctrl = TextEditingController();
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.jumpTo),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(hintText: s.jumpHint(max)),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)), child: Text(s.go)),
        ],
      ),
    );
    if (n == null || !_scroll.isAttached) return;
    // First verse whose printed number is ≥ n (numbers can have gaps).
    var index = numbers.indexWhere((x) => x != null && x >= n);
    if (index < 0) index = song.verses.length - 1;
    _scroll.scrollTo(index: index, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final lib = context.read<Library>();
    final song = lib.song(widget.songId)!;
    final s = S(app.english);
    final p = context.pal;
    final cards = song.isStotra;

    final meta = switch (song.type) {
      SongType.aarti => song.topic,
      SongType.stotra => lib.subtitle(song),
      SongType.abhang => song.number == null
          ? lib.subtitle(song)
          : '${lib.subtitle(song)} · ${s.abhang} ${s.num(song.number!)}',
    };

    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(
        backgroundColor: p.paper,
        actions: [
          const LangToggle(),
          if (cards && song.verses.length > 10 && _tab == 0)
            IconButton(
              tooltip: s.jumpTo,
              onPressed: () => _jump(song),
              icon: Icon(Icons.pin_outlined, color: p.ink),
            ),
          IconButton(
            tooltip: s.tabSaved,
            onPressed: () => app.toggleFavourite(song.id),
            icon: Icon(app.isFavourite(song.id) ? Icons.favorite : Icons.favorite_border,
                color: p.maroon),
          ),
          IconButton(
            tooltip: s.addToPlaylist,
            onPressed: () => showPlaylistSheet(context, song.id),
            icon: Icon(Icons.playlist_add, color: p.ink),
          ),
          IconButton(
            tooltip: s.reportMistake,
            onPressed: () => showReportMistake(context, song),
            icon: Icon(Icons.flag_outlined, color: p.ink),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Column(children: [
            Text(meta, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: p.muted)),
            Text(song.title,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: p.maroon)),
            if (song.needsReview)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.info_outline, size: 14, color: p.muted),
                  const SizedBox(width: 4),
                  Flexible(child: Text(s.needsReview, style: TextStyle(fontSize: 12, color: p.muted))),
                ]),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Segmented(
            labels: [
              switch (song.type) {
                SongType.aarti => s.tabAarti,
                SongType.stotra => s.stotra,
                SongType.abhang => s.abhang,
              },
              s.meaning,
            ],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
        ),
        Expanded(
          child: _tab == 0
              ? (cards
                  ? _VerseCards(
                      song: song,
                      scroll: _scroll,
                      initial: widget.initialVerse,
                      onPresent: (i) => _present(song, i))
                  : _FlowingLyrics(
                      song: song,
                      scroll: _scroll,
                      initial: widget.initialVerse,
                      onPresent: (i) => _present(song, i)))
              : _MeaningView(song: song),
        ),
        _ReaderControls(onPresent: () => _present(song)),
      ]),
    );
  }
}

// --------------------------------------------------------------------------- verse helpers

final _numberMark = RegExp(r'॥\s*([०-९0-9]+)\s*॥\s*$');

/// The printed number of a verse (from its ॥n॥ mark), or its position among non-refrain verses.
int? verseNumber(Song song, int index) {
  final v = song.verses[index];
  if (v.refrain) return null;
  final m = _numberMark.firstMatch(v.mr);
  if (m != null) {
    return int.parse(m.group(1)!.split('').map((c) {
      final d = '०१२३४५६७८९'.indexOf(c);
      return d >= 0 ? '$d' : c;
    }).join());
  }
  return song.verses.take(index + 1).where((x) => !x.refrain).length;
}

String _shareText(BuildContext context, Song song, int index) {
  final lib = context.read<Library>();
  final who = lib.subtitle(song);
  return '${song.verses[index].mr}\n\n— ${song.title}${who.isEmpty || who == song.title ? '' : ', $who'}';
}

Future<void> _copy(BuildContext context, Song song, int index) async {
  final s = S(context.read<AppState>().english);
  await Clipboard.setData(ClipboardData(text: _shareText(context, song, index)));
  if (context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s.copied), duration: const Duration(seconds: 1)));
  }
}

Future<void> _share(BuildContext context, Song song, int index) =>
    SharePlus.instance.share(ShareParams(text: _shareText(context, song, index)));

String _label(S s, Song song, int index) {
  if (song.verses[index].refrain) return s.refrain;
  final n = verseNumber(song, index) ?? index + 1;
  return song.isStotra ? s.verseN(n) : s.charanN(n);
}

/// Bottom sheet with verse actions (used on long-press of a charan).
Future<void> showVerseActions(BuildContext context, Song song, int index,
    {required ValueChanged<int> onPresent}) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Consumer<AppState>(builder: (ctx, app, _) {
      final s = S(app.english);
      final p = ctx.pal;
      final saved = app.isVerseFavourite(song.id, index);
      return SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(_label(s, song, index),
                style: TextStyle(fontWeight: FontWeight.w700, color: p.maroon)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(song.verses[index].text,
                style: TextStyle(fontFamily: 'Tiro', fontSize: 17, height: 1.6, color: p.ink)),
          ),
          ListTile(
            leading: Icon(saved ? Icons.bookmark : Icons.bookmark_border, color: p.maroon),
            title: Text(saved ? s.unsaveVerse : s.saveVerse),
            onTap: () => app.toggleVerseFavourite(song.id, index),
          ),
          ListTile(
            leading: Icon(Icons.copy, color: p.ink),
            title: Text(s.copy),
            onTap: () {
              Navigator.pop(ctx);
              _copy(context, song, index);
            },
          ),
          ListTile(
            leading: Icon(Icons.share_outlined, color: p.ink),
            title: Text(s.share),
            onTap: () {
              Navigator.pop(ctx);
              _share(context, song, index);
            },
          ),
          ListTile(
            leading: Icon(Icons.cast, color: p.ink),
            title: Text(s.presentFromHere),
            onTap: () {
              Navigator.pop(ctx);
              onPresent(index);
            },
          ),
          ListTile(
            leading: Icon(Icons.flag_outlined, color: p.ink),
            title: Text(s.reportMistake),
            onTap: () {
              Navigator.pop(ctx);
              showReportMistake(context, song, verseIndex: index, verseLabel: _label(s, song, index));
            },
          ),
        ]),
      );
    }),
  );
}

// --------------------------------------------------------------------------- stotra: one card per shloka

class _VerseCards extends StatelessWidget {
  final Song song;
  final ItemScrollController scroll;
  final int? initial;
  final ValueChanged<int> onPresent;
  const _VerseCards(
      {required this.song, required this.scroll, required this.initial, required this.onPresent});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = S(app.english);
    final p = context.pal;
    return ScrollablePositionedList.builder(
      itemScrollController: scroll,
      initialScrollIndex: (initial ?? 0).clamp(0, song.verses.length - 1),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      itemCount: song.verses.length,
      itemBuilder: (ctx, i) {
        final v = song.verses[i];
        final saved = app.isVerseFavourite(song.id, i);
        final highlight = initial == i;
        // The number is shown in the badge, so drop the trailing ॥n॥ from the text.
        final text = v.mr.replaceFirst(_numberMark, '॥');
        Widget action(IconData icon, String tip, VoidCallback onTap, {Color? color}) => IconButton(
              tooltip: tip,
              visualDensity: VisualDensity.compact,
              iconSize: 20,
              onPressed: onTap,
              icon: Icon(icon, color: color ?? p.muted),
            );
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: highlight || saved ? p.gold : p.line, width: highlight ? 2 : 1),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Header: number + actions
              Container(
                padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
                decoration: BoxDecoration(
                  color: p.peach.withValues(alpha: p.dark ? .6 : .55),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                ),
                child: Row(children: [
                  Text(_label(s, song, i),
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.maroon)),
                  const Spacer(),
                  action(saved ? Icons.bookmark : Icons.bookmark_border,
                      saved ? s.unsaveVerse : s.saveVerse, () => app.toggleVerseFavourite(song.id, i),
                      color: saved ? p.maroon : null),
                  action(Icons.copy, s.copy, () => _copy(context, song, i)),
                  action(Icons.share_outlined, s.share, () => _share(context, song, i)),
                  action(Icons.cast, s.presentFromHere, () => onPresent(i)),
                  action(Icons.flag_outlined, s.reportMistake, () => showReportMistake(context, song,
                      verseIndex: i, verseLabel: _label(s, song, i))),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                child: Text(text,
                    style: lyricStyle(scale: app.fontScale * .9, color: v.refrain ? p.maroon : p.ink)),
              ),
            ]),
          ),
        );
      },
    );
  }
}

// --------------------------------------------------------------------------- abhang / aarti: flowing text

class _FlowingLyrics extends StatelessWidget {
  final Song song;
  final ItemScrollController scroll;
  final int? initial;
  final ValueChanged<int> onPresent;
  const _FlowingLyrics(
      {required this.song, required this.scroll, required this.initial, required this.onPresent});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final p = context.pal;
    return ScrollablePositionedList.builder(
      itemScrollController: scroll,
      initialScrollIndex: (initial ?? 0).clamp(0, song.verses.length - 1),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      itemCount: song.verses.length,
      itemBuilder: (ctx, i) {
        final v = song.verses[i];
        final saved = app.isVerseFavourite(song.id, i);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onLongPress: () => showVerseActions(context, song, i, onPresent: onPresent),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              decoration: BoxDecoration(
                color: initial == i ? p.peach.withValues(alpha: .6) : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(children: [
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    v.text,
                    textAlign: TextAlign.center,
                    style: lyricStyle(
                      scale: app.fontScale,
                      // First verse and refrains are highlighted.
                      color: (i == 0 || v.refrain) ? p.maroon : p.ink,
                    ),
                  ),
                ),
                if (saved)
                  Positioned(right: 0, top: 0, child: Icon(Icons.bookmark, size: 16, color: p.gold)),
              ]),
            ),
          ),
        );
      },
    );
  }
}

// --------------------------------------------------------------------------- meaning tab

class _MeaningView extends StatelessWidget {
  final Song song;
  const _MeaningView({required this.song});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = S(app.english);
    final p = context.pal;

    if (!song.hasMeaning) return EmptyNote(s.meaningSoon);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        for (var i = 0; i < song.verses.length; i++)
          if (!song.verses[i].refrain)
            Builder(builder: (_) {
              final v = song.verses[i];
              final firstLine = v.mr.split('\n').first.replaceAll(RegExp(r'[।॥0-9०-९]'), '').trim();
              final m = v.meaning;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.line),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${_label(s, song, i)} · $firstLine',
                      style: TextStyle(
                          fontSize: 15 * app.fontScale, color: p.maroon, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(m ?? s.meaningSoon,
                      style: TextStyle(
                          fontSize: 15 * app.fontScale, height: 1.55, color: m == null ? p.muted : p.text2)),
                ]),
              );
            }),
        if (song.words.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Text(s.wordMeanings,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.ink)),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final w in song.words)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: p.peach, borderRadius: BorderRadius.circular(10)),
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: w.word, style: TextStyle(fontWeight: FontWeight.w700, color: p.maroon)),
                  TextSpan(text: ' = ${w.meaning}', style: TextStyle(color: p.text2)),
                ])),
              ),
          ]),
        ],
      ],
    );
  }
}

// --------------------------------------------------------------------------- bottom controls

class _ReaderControls extends StatelessWidget {
  final VoidCallback onPresent;
  const _ReaderControls({required this.onPresent});

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final s = S(context.watch<AppState>().english);
    final p = context.pal;
    Widget ctrl(Widget icon, String label, VoidCallback onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.sand, shape: BoxShape.circle),
                child: icon,
              ),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontSize: 12, color: p.brown)),
            ]),
          ),
        );
    final t = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.maroon);
    return Container(
      decoration: BoxDecoration(color: p.card, border: Border(top: BorderSide(color: p.line))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            ctrl(Text('अ-', style: t), s.smaller, () => app.changeFont(-0.1)),
            ctrl(Text('अ+', style: t), s.larger, () => app.changeFont(0.1)),
            ctrl(Icon(p.dark ? Icons.light_mode : Icons.dark_mode, color: p.maroon, size: 20),
                p.dark ? s.lightMode : s.darkMode, () => app.toggleDark(currentlyDark: p.dark)),
            ctrl(Icon(Icons.cast, color: p.maroon, size: 20), s.present, onPresent),
          ]),
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------------- playlists

/// Bottom sheet to add/remove a song from playlists, or create one.
Future<void> showPlaylistSheet(BuildContext context, String songId) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Consumer<AppState>(builder: (ctx, app, _) {
      final s = S(app.english);
      final p = ctx.pal;
      return SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(s.addToPlaylist, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          for (final pl in app.playlists)
            CheckboxListTile(
              value: pl.songIds.contains(songId),
              activeColor: p.maroon,
              title: Text(pl.name),
              subtitle: Text(s.items(pl.songIds.length)),
              onChanged: (_) => app.toggleInPlaylist(pl.id, songId),
            ),
          ListTile(
            leading: Icon(Icons.add, color: p.saffron),
            title: Text(s.newPlaylist, style: TextStyle(color: p.saffron)),
            onTap: () async {
              final name = await askPlaylistName(ctx);
              if (name != null && name.trim().isNotEmpty) {
                final created = app.createPlaylist(name);
                app.toggleInPlaylist(created.id, songId);
              }
            },
          ),
          const SizedBox(height: 8),
        ]),
      );
    }),
  );
}

Future<String?> askPlaylistName(BuildContext context) {
  final s = S(context.read<AppState>().english);
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.newPlaylist),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: InputDecoration(hintText: s.playlistName),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(s.create)),
      ],
    ),
  );
}
