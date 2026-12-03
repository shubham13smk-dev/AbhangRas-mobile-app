import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/library.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _deityColors = {
  'ganpati': Color(0xFFFDEBD3),
  'vitthal': Color(0xFFE8E4F7),
  'devi': Color(0xFFFBE0E0),
  'datta': Color(0xFFE2F0E4),
  'shankar': Color(0xFFE0ECF7),
  'maruti': Color(0xFFFBE8D0),
};

class AartiScreen extends StatefulWidget {
  const AartiScreen({super.key});
  @override
  State<AartiScreen> createState() => _AartiScreenState();
}

class _AartiScreenState extends State<AartiScreen> {
  String? _deity;

  @override
  Widget build(BuildContext context) {
    final en = context.watch<AppState>().english;
    final lib = context.read<Library>();
    final s = S(en);
    final all = lib.aartis;
    final shown = _deity == null ? all : all.where((a) => a.deityId == _deity).toList();
    final today = lib.todaysAarti(DateTime.now());

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.aartiLibrary,
                      style: TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w800, color: context.pal.maroon)),
                  Text(s.aartiCount(all.length),
                      style: TextStyle(fontSize: 14, color: context.pal.muted)),
                ]),
              ),
              const LangToggle(),
            ]),
          ),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                Pill(s.all, selected: _deity == null, onTap: () => setState(() => _deity = null)),
                for (final d in lib.deities)
                  Pill(d.name.replaceFirst(RegExp(r'^(श्री |Shri )'), ''),
                      selected: _deity == d.id, onTap: () => setState(() => _deity = d.id)),
              ],
            ),
          ),
          // Today's aarti banner
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
            child: GestureDetector(
              onTap: () => openReader(context, today),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.pal.line),
                  gradient: LinearGradient(
                      colors: [context.pal.tile(const Color(0xFFFDEBD3)), context.pal.tile(const Color(0xFFF8D3A8))],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.todaysAarti,
                      style: TextStyle(
                          fontSize: 13, color: context.pal.saffron, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(today.title,
                      style: TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w700, color: context.pal.maroon)),
                  Text(today.topic,
                      style: TextStyle(fontSize: 13, color: context.pal.brown)),
                ]),
              ),
            ),
          ),
          for (final a in shown)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Material(
                color: context.pal.card,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: context.pal.line)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => openReader(context, a),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: context.pal.tile(_deityColors[a.deityId] ?? const Color(0xFFFDEBD3)),
                            borderRadius: BorderRadius.circular(12)),
                        child: Text(
                            (lib.deity(a.deityId)?.mr ?? 'आ')
                                .replaceFirst('श्री ', '')
                                .characters
                                .first,
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: context.pal.maroon)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(a.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                          Text(a.topic,
                              style: TextStyle(fontSize: 13, color: context.pal.muted)),
                        ]),
                      ),
                      Icon(Icons.chevron_right, color: context.pal.muted),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
