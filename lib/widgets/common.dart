import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/library.dart';
import '../models.dart';
import '../screens/reader_screen.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';

/// मराठी | EN switch shown in headers. [onDark] = on the presentation screen's dark backdrop.
class LangToggle extends StatelessWidget {
  final bool onDark;
  const LangToggle({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final p = context.pal;
    final selBg = onDark ? Brand.gold : p.maroon;
    final selFg = onDark ? const Color(0xFF2B1D14) : p.onMaroon;
    final fg = onDark ? Brand.gold : p.brown;
    Widget seg(String label, bool on, bool en) => GestureDetector(
          onTap: () => app.setEnglish(en),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
            decoration: BoxDecoration(
              color: on ? selBg : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? selFg : fg)),
          ),
        );
    return Semantics(
      label: 'Language',
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: onDark ? Colors.white.withValues(alpha: .08) : p.sand,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: onDark ? Brand.gold.withValues(alpha: .35) : p.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          seg('मराठी', !app.english, false),
          seg('EN', app.english, true),
        ]),
      ),
    );
  }
}

/// Sun/moon button that switches the whole app between light and dark.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = context.pal.dark;
    final s = S(context.watch<AppState>().english);
    return IconButton(
      tooltip: dark ? s.lightMode : s.darkMode,
      onPressed: () => context.read<AppState>().toggleDark(currentlyDark: dark),
      icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: context.pal.muted),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
        child: Row(children: [
          Expanded(
              child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700))),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Text(action!, style: TextStyle(color: context.pal.saffron, fontSize: 14)),
            ),
        ]),
      );
}

class Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const Pill(this.label, {super.key, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? p.maroon : p.sand,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(label,
              style: TextStyle(fontSize: 14, color: selected ? p.onMaroon : p.brown)),
        ),
      ),
    );
  }
}

/// Segmented control (अभंग | अर्थ, सर्व | अभंग | आरती …).
class Segmented extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  const Segmented({super.key, required this.labels, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.sand, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: i == index ? p.card : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: i == index && !p.dark
                        ? [BoxShadow(color: p.maroon.withValues(alpha: .12), blurRadius: 3)]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(labels[i],
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: i == index ? p.maroon : p.brown,
                      )),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SaintAvatar extends StatelessWidget {
  final Saint saint;
  final double size;
  const SaintAvatar(this.saint, {super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final letter = Center(
      child: Text(saint.initial,
          style: TextStyle(
              fontFamily: 'Tiro', fontSize: size * .38, color: context.pal.maroon, height: 1.2)),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.pal.sand,
        shape: BoxShape.circle,
        border: Border.all(color: context.pal.gold, width: size > 70 ? 3 : 2),
      ),
      child: ClipOval(
        // Portrait from assets/images/saints/<id>.jpg; falls back to the initial letter.
        child: Image.asset(
          'assets/images/saints/${saint.id}.jpg',
          fit: BoxFit.cover,
          cacheWidth: (size * 3).round(),
          semanticLabel: saint.name,
          errorBuilder: (_, __, ___) => letter,
        ),
      ),
    );
  }
}

/// Standard row for an abhang / aarti in any list.
class SongTile extends StatelessWidget {
  final Song song;
  final Widget? leading;
  final Widget? trailing;
  final String? subtitle;
  const SongTile(this.song, {super.key, this.leading, this.trailing, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final lib = context.read<Library>();
    return InkWell(
      onTap: () => openReader(context, song),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 20),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.pal.line))),
        child: Row(children: [
          if (leading != null) ...[leading!, const SizedBox(width: 14)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              Text(subtitle ?? lib.subtitle(song),
                  style: TextStyle(fontSize: 13, color: context.pal.muted)),
            ]),
          ),
          trailing ??
              (app.isFavourite(song.id)
                  ? Icon(Icons.favorite, color: context.pal.saffron, size: 20)
                  : Icon(Icons.chevron_right, color: context.pal.muted)),
        ]),
      ),
    );
  }
}

class NumberBadge extends StatelessWidget {
  final int n;
  const NumberBadge(this.n, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 36),
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: context.pal.peach, borderRadius: BorderRadius.circular(10)),
        child: Text(S(context.watch<AppState>().english).num(n),
            style: TextStyle(
                color: context.pal.saffron, fontWeight: FontWeight.w700, fontSize: 14)),
      );
}

class EmptyNote extends StatelessWidget {
  final String text;
  const EmptyNote(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.pal.muted, fontSize: 15)),
      );
}

void openReader(BuildContext context, Song song) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReaderScreen(songId: song.id)));
}
