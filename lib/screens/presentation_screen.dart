import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/library.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Full-screen, landscape, one verse at a time — for projecting during bhajan.
class PresentationScreen extends StatefulWidget {
  final String songId;
  final int initialIndex;
  const PresentationScreen({super.key, required this.songId, this.initialIndex = 0});
  @override
  State<PresentationScreen> createState() => _PresentationScreenState();
}

class _PresentationScreenState extends State<PresentationScreen> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  double _scale = 1.0;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _pages.dispose();
    super.dispose();
  }

  void _go(int delta, int count) {
    final target = (_index + delta).clamp(0, count - 1);
    _pages.animateToPage(target,
        duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final en = context.watch<AppState>().english;
    final lib = context.read<Library>();
    final s = S(en);
    final song = lib.song(widget.songId)!;
    final verses = song.verses;
    const gold = Brand.gold;

    Widget btn(String label, VoidCallback onTap) => OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFFFE2B8),
            backgroundColor: Colors.white.withValues(alpha: .06),
            side: BorderSide(color: gold.withValues(alpha: .35)),
            shape: const StadiumBorder(),
          ),
          child: Text(label),
        );

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -.2),
            radius: 1.1,
            colors: [Color(0xFF3A160F), Color(0xFF140A06)],
          ),
        ),
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 12, 0),
              child: Row(children: [
                Expanded(
                  child: Text('${song.title} · ${lib.subtitle(song)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: gold, fontSize: 14)),
                ),
                const LangToggle(onDark: true),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: gold),
                ),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: verses.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => GestureDetector(
                  // Tap right half → next, left half → previous.
                  onTapUp: (d) {
                    final w = MediaQuery.sizeOf(context).width;
                    _go(d.globalPosition.dx > w / 2 ? 1 : -1, verses.length);
                  },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 48),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          verses[i].text,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Tiro',
                            fontSize: 38 * _scale,
                            height: 1.5,
                            fontWeight: FontWeight.w400,
                            color: verses[i].refrain ? gold : const Color(0xFFFFF1DC),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Text(s.verseOf(_index + 1, verses.length),
                style: const TextStyle(color: gold, fontSize: 14)),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
              child: Row(children: [
                btn('‹ ${s.previous}', () => _go(-1, verses.length)),
                const Spacer(),
                for (var i = 0; i < verses.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? gold : gold.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                const Spacer(),
                btn('अ−', () => setState(() => _scale = (_scale - .1).clamp(.6, 1.8))),
                const SizedBox(width: 8),
                btn('अ+', () => setState(() => _scale = (_scale + .1).clamp(.6, 1.8))),
                const SizedBox(width: 8),
                btn('${s.next} ›', () => _go(1, verses.length)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
