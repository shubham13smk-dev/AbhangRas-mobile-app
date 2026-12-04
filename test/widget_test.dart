import 'package:abhang_ras/data/library.dart' show appNow;
import 'package:abhang_ras/main.dart';
import 'package:abhang_ras/screens/reader_screen.dart' as reader;
import 'package:abhang_ras/widgets/report_mistake.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:abhang_ras/models.dart';
import 'package:abhang_ras/screens/reader_screen.dart' show verseNumber;
import 'package:abhang_ras/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  group('Library', () {
    final lib = loadTestLibrary();

    test('loads saints, deities, abhangs and aartis', () {
      expect(lib.saints, isNotEmpty);
      expect(lib.aartis, isNotEmpty);
      expect(lib.countFor('tukaram'), greaterThan(4000));
      for (final s in lib.songs) {
        expect(s.verses, isNotEmpty, reason: s.id);
        expect(s.titleMr.trim(), isNotEmpty, reason: s.id);
        if (s.isAarti) {
          expect(lib.deity(s.deityId), isNotNull, reason: s.id);
        } else {
          expect(lib.saint(s.saintId), isNotNull, reason: s.id);
        }
      }
    });

    test('imported Gatha keeps numbers and sources', () {
      final g2 = lib.song('tukaram-2')!;
      expect(g2.number, 2);
      expect(g2.titleMr, startsWith('सुंदर तें ध्यान'));
      expect(g2.needsReview, isFalse); // Gatha 1–600 are clean on Wikisource
      expect(lib.song('tukaram-601')!.needsReview, isTrue);
      expect(lib.sources[g2.sourceIndex].url, contains('wikisource'));
    });

    test('other saints imported from Wikisource', () {
      expect(lib.countFor('namdev'), greaterThanOrEqualTo(100));
      final p = lib.song('dnyaneshwar-pasaydan')!;
      expect(p.titleMr, 'पसायदान');
      expect(p.verses, hasLength(9));
      expect(lib.search('pasaydan').first.id, 'dnyaneshwar-pasaydan');
    });

    test('Ramdas stotras form their own section', () {
      final works = lib.stotraWorks;
      final names = works.map((w) => w.first.workMr).toList();
      expect(names, containsAll(['मनाचे श्लोक', 'करुणाष्टके', 'मारुती स्तोत्रे', 'सवाई']));
      final manache = works.firstWhere((w) => w.first.workMr == 'मनाचे श्लोक');
      expect(manache, hasLength(1));
      expect(manache.first.verses.length, greaterThan(200));
      expect(works.firstWhere((w) => w.first.workMr == 'मारुती स्तोत्रे'), hasLength(14));
      // Stotras are not abhangs: Ramdas is not in the abhang saints list.
      expect(lib.abhangSaints.map((s) => s.id), isNot(contains('ramdas')));
      expect(lib.search('bhimarupi').first.id, 'ramdas-maruti-stotra-1');
      expect(lib.saint('ramdas')!.initial, 'रा');
    });

    test('shloka numbers follow the printed marks (gaps preserved)', () {
      final m = lib.song('ramdas-manache-shlok')!;
      expect(verseNumber(m, 0), 1);
      expect(verseNumber(m, 74), 75);
      expect(verseNumber(m, 75), 77); // shloka 76 is missing on Wikisource
      final aarti = lib.song('ar-ganpati-sukhakarta')!;
      expect(verseNumber(aarti, 1), isNull); // refrain
    });

    test('meanings overlay is applied by verse index', () {
      final g2 = lib.song('tukaram-2')!;
      expect(g2.verses[0].meaningMr, contains('विटेवर'));
      expect(g2.verses[1].refrain, isTrue);
      expect(g2.verses[1].meaningEn, contains('tulsi'));
      expect(g2.words, isNotEmpty);
      expect(g2.titleEn, 'Sundar te dhyan ubhe vitevari');
    });

    test('English search tolerates spelling variants', () {
      for (final q in ['vitthal', 'vithal', 'Withal', 'VITTHAL']) {
        expect(lib.search(q).any((s) => s.id == 'ar-vitthal-yuge'), isTrue, reason: q);
      }
    });

    test('Marathi and transliterated title search find the abhang', () {
      expect(lib.search('सुंदर तें ध्यान').first.id, 'tukaram-2');
      expect(lib.search('sundar ten dhyan').map((s) => s.id), contains('tukaram-2'));
    });

    test('todays aarti follows weekday', () {
      expect(lib.todaysAarti(DateTime(2026, 11, 28)).deityId, 'maruti'); // Saturday
      expect(lib.todaysAarti(DateTime(2026, 11, 24)).deityId, 'ganpati'); // Tuesday
    });

    test('verse of the day prefers proofread texts', () {
      for (var d = 0; d < 30; d++) {
        expect(lib.verseOfTheDay(DateTime(2026, 1, 1).add(Duration(days: d))).needsReview, isFalse);
      }
    });

    test('saint initial keeps conjuncts together', () {
      expect(lib.saint('dnyaneshwar')!.initial, 'ज्ञा');
      expect(lib.saint('tukaram')!.initial, 'तु');
    });

    test('aarti refrain parsed', () {
      final a = lib.song('ar-ganpati-sukhakarta')!;
      expect(a.type, SongType.aarti);
      expect(a.verses.where((v) => v.refrain), hasLength(1));
    });
  });

  testWidgets('app starts and toggles to English', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(AbhangRasApp(library: loadTestLibrary(), prefs: prefs));
    await tester.pumpAndSettle();

    expect(find.text('अभंगरस'), findsOneWidget);
    await tester.tap(find.text('EN').first);
    await tester.pumpAndSettle();
    expect(find.text('AbhangRas'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('English mode changes labels only, never the abhang text', (tester) async {
    SharedPreferences.setMockInitialValues({'english': true});
    final prefs = await SharedPreferences.getInstance();
    final lib = loadTestLibrary();
    await tester.pumpWidget(AbhangRasApp(library: lib, prefs: prefs));
    await tester.pumpAndSettle();

    // UI labels are English…
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Abhang of the day'), findsOneWidget);
    // …but the verse of the day and saint names stay in Marathi.
    final votd = lib.verseOfTheDay(appNow());
    expect(find.text(votd.verses.first.mr), findsOneWidget);
    expect(find.textContaining(votd.verses.first.en.split('\n').first), findsNothing);
    expect(find.text('तुकाराम'), findsOneWidget);
  });

  test('theme mode and saved verses persist', () async {
    SharedPreferences.setMockInitialValues({'night': true}); // old reader flag
    final prefs = await SharedPreferences.getInstance();
    final app = AppState(prefs);
    expect(app.themeMode, 'dark'); // migrated
    app.toggleDark(currentlyDark: true);
    expect(app.themeMode, 'light');
    app.toggleVerseFavourite('ramdas-manache-shlok', 4);
    expect(AppState(prefs).isVerseFavourite('ramdas-manache-shlok', 4), isTrue);
    app.toggleVerseFavourite('ramdas-manache-shlok', 4);
    expect(AppState(prefs).verseFavourites, isEmpty);
  });

  testWidgets('English app name stays on one line on narrow phones', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'english': true});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(AbhangRasApp(library: loadTestLibrary(), prefs: prefs));
    await tester.pumpAndSettle();

    final name = find.text('AbhangRas');
    expect(name, findsOneWidget);
    final style = tester.widget<Text>(name).style!;
    // One line tall (font size × line height), not two.
    expect(tester.getSize(name).height, lessThan(style.fontSize! * 2));
    expect(tester.takeException(), isNull);
  });

  test('mistake report email has the location, texts and version', () {
    final lib = loadTestLibrary();
    final song = lib.song('tukaram-601')!;
    final r = buildMistakeReport(
      song: song,
      who: lib.subtitle(song),
      verseIndex: 1,
      verseLabel: 'धृपद',
      suggestion: 'नवा मजकूर',
      note: 'शासकीय गाथा पृ. १२',
      appVersion: '0.3.0+3',
    );
    expect(r.subject, contains('गाथा ६०१'));
    expect(r.subject, contains('धृपद'));
    expect(r.body, contains(song.verses[1].mr));
    expect(r.body, contains('नवा मजकूर'));
    expect(r.body, contains('शासकीय गाथा पृ. १२'));
    expect(r.body, contains('tukaram-601'));
    expect(r.body, contains('AbhangRas 0.3.0+3'));
    expect(r.mailto.scheme, 'mailto');
    expect(r.mailto.toString(), contains('shubham13smk@gmail.com'));
    expect(Uri.decodeComponent(r.mailto.toString()), contains('नवा मजकूर'));
  });

  testWidgets('report a mistake from the reader; no email app copies the report', (tester) async {
    String? copied;
    Uri? attempted;
    PackageInfo.setMockInitialValues(appName: 'AbhangRas', packageName: 'com.abhangras.abhang_ras',
        version: '0.3.0', buildNumber: '3', buildSignature: '');
    openMailto = (uri) async {
      attempted = uri;
      return false; // simulate a phone with no email app
    };
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(AbhangRasApp(library: loadTestLibrary(), prefs: prefs));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(HomeShell))).push(
        MaterialPageRoute(builder: (_) => const reader.ReaderScreen(songId: 'tukaram-601')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('चूक कळवा'));
    await tester.pumpAndSettle();
    expect(find.text('ईमेलने पाठवा'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'टीप');
    await tester.tap(find.text('ईमेलने पाठवा'));
    await tester.pumpAndSettle();
    expect(attempted?.scheme, 'mailto');
    // No email app → the report is copied instead.
    expect(copied, contains('tukaram-601'));
    expect(copied, contains('AbhangRas 0.3.0+3')); // real installed version
    expect(find.textContaining('shubham13smk@gmail.com'), findsOneWidget);
  });
}
