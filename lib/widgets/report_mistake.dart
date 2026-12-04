import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../data/library.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';

/// Opens a mailto: link; returns false when no email app could handle it.
/// Replaceable in tests.
Future<bool> Function(Uri) openMailto =
    (uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

/// A correction report, ready to send by email.
class MistakeReport {
  final String subject, body;
  const MistakeReport(this.subject, this.body);

  Uri get mailto => Uri.parse('mailto:${AppConfig.reportEmail}'
      '?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}');
}

/// Builds the email for a reported mistake. [verseIndex] is null for the whole text.
/// [verseLabel] is e.g. "चरण २" / "श्लोक ७".
MistakeReport buildMistakeReport({
  required Song song,
  required String who,
  required int? verseIndex,
  required String? verseLabel,
  required String suggestion,
  required String note,
  required String appVersion,
}) {
  final where = [
    song.title,
    if (song.number != null && song.isAbhang) 'गाथा ${S.mr(song.number!)}',
    if (verseLabel != null) verseLabel,
  ].join(' · ');
  final current = verseIndex == null ? song.verses.map((v) => v.mr).join('\n\n') : song.verses[verseIndex].mr;
  final body = StringBuffer()
    ..writeln('रचना / Text: ${song.title}')
    ..writeln('कवी / Author: $who')
    ..writeln('ID: ${song.id}${verseIndex == null ? '' : '  (verse ${verseIndex + 1})'}')
    ..writeln()
    ..writeln('सध्याचा मजकूर / Current text:')
    ..writeln(current)
    ..writeln()
    ..writeln('सुचवलेली दुरुस्ती / Suggested correction:')
    ..writeln(suggestion.trim().isEmpty ? '—' : suggestion.trim())
    ..writeln();
  if (note.trim().isNotEmpty) {
    body
      ..writeln('टीप / Note:')
      ..writeln(note.trim())
      ..writeln();
  }
  body.writeln('— AbhangRas $appVersion');
  return MistakeReport('अभंगरस: चूक — $where', body.toString());
}

/// Opens the report form for a verse (or the whole text when [verseIndex] is null).
Future<void> showReportMistake(BuildContext context, Song song,
    {int? verseIndex, String? verseLabel}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReportSheet(song: song, verseIndex: verseIndex, verseLabel: verseLabel),
  );
}

class _ReportSheet extends StatefulWidget {
  final Song song;
  final int? verseIndex;
  final String? verseLabel;
  const _ReportSheet({required this.song, this.verseIndex, this.verseLabel});
  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  late final _suggestion = TextEditingController(
      text: widget.verseIndex == null ? '' : widget.song.verses[widget.verseIndex!].mr);
  final _note = TextEditingController();

  @override
  void dispose() {
    _suggestion.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final s = S(context.read<AppState>().english);
    // Installed app version, so a correction can be matched to the text the reader saw.
    var version = '?';
    try {
      final info = await PackageInfo.fromPlatform();
      version = '${info.version}+${info.buildNumber}';
    } catch (_) {}
    if (!mounted) return;
    final report = buildMistakeReport(
      song: widget.song,
      who: context.read<Library>().subtitle(widget.song),
      verseIndex: widget.verseIndex,
      verseLabel: widget.verseLabel,
      suggestion: _suggestion.text,
      note: _note.text,
      appVersion: version,
    );
    var opened = false;
    try {
      opened = await openMailto(report.mailto);
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    if (!opened) {
      // No email app: copy the report so it can be pasted anywhere.
      await Clipboard.setData(ClipboardData(text: '${report.subject}\n\n${report.body}'));
      messenger.showSnackBar(SnackBar(
        content: Text(s.noEmailApp(AppConfig.reportEmail)),
        duration: const Duration(seconds: 6),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S(context.watch<AppState>().english);
    final p = context.pal;
    final current = widget.verseIndex == null ? null : widget.song.verses[widget.verseIndex!].mr;
    InputDecoration deco(String label, [String? hint]) => InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: p.card,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: p.line)),
        );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.flag_outlined, color: p.maroon),
              const SizedBox(width: 8),
              Expanded(
                child: Text(s.reportMistake,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.ink)),
              ),
            ]),
            const SizedBox(height: 4),
            Text(
              [widget.song.title, if (widget.verseLabel != null) widget.verseLabel!].join(' · '),
              style: TextStyle(fontSize: 13, color: p.muted),
            ),
            if (current != null) ...[
              const SizedBox(height: 12),
              Text(s.currentText, style: TextStyle(fontSize: 13, color: p.brown)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: p.peach, borderRadius: BorderRadius.circular(12)),
                child: Text(current,
                    style: TextStyle(fontFamily: 'Tiro', fontSize: 16, height: 1.6, color: p.ink)),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _suggestion,
              minLines: 2,
              maxLines: 6,
              style: const TextStyle(fontFamily: 'Tiro', fontSize: 16, height: 1.5),
              decoration: deco(s.suggestedFix, s.suggestedFixHint),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _note,
              minLines: 1,
              maxLines: 4,
              decoration: deco(s.reportNote, s.reportNoteHint),
            ),
            const SizedBox(height: 8),
            Text(s.reportPrivacy(AppConfig.reportEmail), style: TextStyle(fontSize: 12, color: p.muted)),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _send,
              icon: const Icon(Icons.email_outlined),
              label: Text(s.sendEmail),
              style: FilledButton.styleFrom(
                backgroundColor: p.maroon,
                foregroundColor: p.onMaroon,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
