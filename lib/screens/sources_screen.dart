import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/library.dart';
import '../state/app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Attribution for every content set (required by CC BY-SA for Wikisource texts).
class SourcesScreen extends StatelessWidget {
  const SourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S(context.watch<AppState>().english);
    final lib = context.read<Library>();

    Widget copyable(String label, String url) => InkWell(
          onTap: () {
            Clipboard.setData(ClipboardData(text: url));
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(url), duration: const Duration(seconds: 2)));
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text('$label: $url',
                style: TextStyle(
                    color: context.pal.saffron, fontSize: 13, decoration: TextDecoration.underline)),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(s.sources)),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text(s.sourcesIntro, style: TextStyle(color: context.pal.brown, fontSize: 15)),
        const SizedBox(height: 16),
        for (final src in lib.sources)
          if (src.count > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.pal.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.pal.line),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(src.name,
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700, color: context.pal.maroon)),
                Text(s.textsCount(src.count),
                    style: TextStyle(color: context.pal.muted, fontSize: 13)),
                const SizedBox(height: 6),
                Text('${s.licence}: ${src.license}', style: const TextStyle(fontSize: 14)),
                if (src.retrieved != null)
                  Text(s.retrievedOn(src.retrieved!),
                      style: TextStyle(color: context.pal.muted, fontSize: 13)),
                if (src.url != null) copyable('URL', Uri.decodeFull(src.url!)),
                if (src.licenseUrl != null) copyable(s.licence, src.licenseUrl!),
              ]),
            ),
        const SizedBox(height: 8),
        Text(s.pictures,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: context.pal.maroon)),
        const SizedBox(height: 6),
        const _PictureCredits(),
        const SizedBox(height: 12),
        Text(s.fontsCredit, style: TextStyle(color: context.pal.muted, fontSize: 13)),
      ]),
    );
  }
}

/// Credits for saint portraits (assets/images/saints/credits.json, from Wikimedia Commons).
class _PictureCredits extends StatelessWidget {
  const _PictureCredits();

  @override
  Widget build(BuildContext context) {
    final lib = context.read<Library>();
    return FutureBuilder<String>(
      future: rootBundle.loadString('assets/images/saints/credits.json'),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final credits = (jsonDecode(snap.data!) as Map<String, dynamic>).cast<String, dynamic>();
        return Column(children: [
          for (final e in credits.entries)
            if (lib.saint(e.key) case final saint?)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SaintAvatar(saint, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${saint.name}: ${e.value['artist']} — ${e.value['license']}\n'
                      'Wikimedia Commons: ${e.value['file']}',
                      style: TextStyle(fontSize: 13, color: context.pal.brown),
                    ),
                  ),
                ]),
              ),
        ]);
      },
    );
  }
}
