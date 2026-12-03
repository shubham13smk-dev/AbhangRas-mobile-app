import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/library.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Tappable search bar that opens [SearchScreen].
class SearchField extends StatelessWidget {
  const SearchField({super.key});
  @override
  Widget build(BuildContext context) {
    final s = S(context.watch<AppState>().english);
    return GestureDetector(
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: context.pal.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.pal.line),
        ),
        child: Row(children: [
          Icon(Icons.search, color: context.pal.muted, size: 20),
          const SizedBox(width: 10),
          Text(s.searchHint, style: TextStyle(color: context.pal.muted, fontSize: 15)),
        ]),
      ),
    );
  }
}

enum _Scope { all, abhang, aarti, stotra }

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  _Scope _scope = _Scope.all;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _setQuery(String q) {
    _ctrl.text = q;
    _ctrl.selection = TextSelection.collapsed(offset: q.length);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final lib = context.read<Library>();
    final en = app.english;
    final s = S(en);
    final q = _ctrl.text.trim();
    final results = lib.search(q);
    final nAb = results.where((r) => r.isAbhang).length;
    final nAr = results.where((r) => r.isAarti).length;
    final nSt = results.where((r) => r.isStotra).length;
    final shown = switch (_scope) {
      _Scope.all => results,
      _Scope.abhang => results.where((r) => r.isAbhang).toList(),
      _Scope.aarti => results.where((r) => r.isAarti).toList(),
      _Scope.stotra => results.where((r) => r.isStotra).toList(),
    };

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
            child: Row(children: [
              const BackButton(),
              Expanded(
                child: Text(s.search,
                    style: TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800, color: context.pal.maroon)),
              ),
              const LangToggle(),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _ctrl,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              onSubmitted: app.addSearch,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: s.searchHint,
                prefixIcon: Icon(Icons.search, color: context.pal.muted),
                suffixIcon: q.isEmpty
                    ? null
                    : IconButton(icon: const Icon(Icons.close), onPressed: () => _setQuery('')),
                filled: true,
                fillColor: context.pal.card,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: context.pal.line)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: context.pal.saffron, width: 2)),
              ),
            ),
          ),
          if (q.isNotEmpty)
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
                children: [
                  Pill('${s.all} ${s.num(results.length)}',
                      selected: _scope == _Scope.all,
                      onTap: () => setState(() => _scope = _Scope.all)),
                  Pill('${s.abhang} ${s.num(nAb)}',
                      selected: _scope == _Scope.abhang,
                      onTap: () => setState(() => _scope = _Scope.abhang)),
                  Pill('${s.tabAarti} ${s.num(nAr)}',
                      selected: _scope == _Scope.aarti,
                      onTap: () => setState(() => _scope = _Scope.aarti)),
                  Pill('${s.tabStotra} ${s.num(nSt)}',
                      selected: _scope == _Scope.stotra,
                      onTap: () => setState(() => _scope = _Scope.stotra)),
                ],
              ),
            ),
          Expanded(
            child: q.isEmpty
                ? _RecentSearches(onPick: _setQuery)
                : shown.isEmpty
                    ? EmptyNote(s.noResults)
                    : ListView.builder(
                        itemCount: shown.length,
                        itemBuilder: (_, i) {
                          final r = shown[i];
                          return GestureDetector(
                            onTapDown: (_) => app.addSearch(q),
                            child: SongTile(
                              r,
                              leading: _TypeTag(r),
                              subtitle: lib.subtitle(r),
                            ),
                          );
                        },
                      ),
          ),
        ]),
      ),
    );
  }
}

class _TypeTag extends StatelessWidget {
  final Song song;
  const _TypeTag(this.song);
  @override
  Widget build(BuildContext context) {
    final s = S(context.watch<AppState>().english);
    final (label, bg, fg) = switch (song.type) {
      SongType.aarti => (s.tabAarti, context.pal.peach, context.pal.saffron),
      SongType.stotra => (s.stotra, context.pal.tile(const Color(0xFFE8E4F7)), context.pal.dark ? const Color(0xFFB9B0F0) : const Color(0xFF4B3F8F)),
      SongType.abhang => (s.abhang, context.pal.tile(const Color(0xFFF6E1E1)), context.pal.maroon),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class _RecentSearches extends StatelessWidget {
  final ValueChanged<String> onPick;
  const _RecentSearches({required this.onPick});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = S(app.english);
    final items = app.recentSearches.isEmpty
        ? const ['vitthal', 'तुकाराम', 'ganpati', 'pandhari']
        : app.recentSearches;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(s.recentSearches,
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w700, color: context.pal.muted, letterSpacing: .6)),
      const SizedBox(height: 10),
      Wrap(runSpacing: 8, children: [
        for (final r in items) Pill(r, selected: false, onTap: () => onPick(r)),
      ]),
    ]);
  }
}
