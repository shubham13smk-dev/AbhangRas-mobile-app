// Renders key screens to PNGs with the real fonts, for visual review.
// Run: flutter test test/screenshots_test.dart --update-goldens
@Tags(['screenshots'])
library;

import 'dart:io';

import 'package:abhang_ras/data/library.dart' show appNow;
import 'package:abhang_ras/main.dart';
import 'package:abhang_ras/screens/presentation_screen.dart';
import 'package:abhang_ras/screens/reader_screen.dart';
import 'package:abhang_ras/screens/saints_screen.dart';
import 'package:abhang_ras/screens/search_screen.dart';
import 'package:abhang_ras/screens/sources_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
  }
  await loader.load();
}

void main() {
  final lib = loadTestLibrary();

  setUpAll(() async {
    // Daily picks depend on the date; pin it so screenshots don't change every day.
    appNow = () => DateTime(2026, 11, 28); // a Saturday

    await _loadFont('Mukta', [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'])
        'assets/fonts/Mukta-$w.ttf'
    ]);
    await _loadFont('Tiro', ['assets/fonts/TiroDevanagariMarathi-Regular.ttf']);
    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
        '${Platform.environment['USERPROFILE']}/flutter';
    await _loadFont('MaterialIcons',
        ['$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf']);
  });

  Future<void> shoot(WidgetTester tester, String name,
      {Map<String, Object> prefs = const {},
      Widget? push,
      Size size = const Size(390, 844),
      Future<void> Function()? act}) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    await tester.pumpWidget(AbhangRasApp(library: lib, prefs: sp));
    await tester.pumpAndSettle();
    if (push != null) {
      Navigator.of(tester.element(find.byType(HomeShell))).push(
          MaterialPageRoute(builder: (_) => push));
      await tester.pumpAndSettle();
    }
    if (act != null) {
      await act();
      await tester.pumpAndSettle();
    }
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  final seeded = <String, Object>{
    'favourites': ['tukaram-2', 'ar-ganpati-sukhakarta', 'ab-dnyaneshwar-roop'],
    'recent': ['ab-dnyaneshwar-roop', 'ab-eknath-maher'],
    'playlists':
        '[{"id":"1","name":"एकादशी भजन","songs":["tukaram-2","ab-eknath-maher"]},{"id":"2","name":"गणेशोत्सव आरती","songs":["ar-ganpati-sukhakarta"]}]',
  };

  testWidgets('01 home', (t) => shoot(t, '01-home', prefs: seeded));
  testWidgets('02 home english',
      (t) => shoot(t, '02-home-en', prefs: {...seeded, 'english': true}));
  testWidgets('03 saint', (t) => shoot(t, '03-saint', push: const SaintDetailScreen(saintId: 'tukaram')));
  testWidgets('04 reader', (t) => shoot(t, '04-reader', push: const ReaderScreen(songId: 'tukaram-2')));
  testWidgets('05 meaning', (t) async {
    await shoot(t, '05-meaning',
        push: const ReaderScreen(songId: 'tukaram-2'),
        act: () => t.tap(find.text('अर्थ')));
  });
  testWidgets('06 aarti tab', (t) async {
    await shoot(t, '06-aarti', act: () => t.tap(find.text('आरती').last));
  });
  testWidgets('07 search en', (t) async {
    await shoot(t, '07-search-en',
        prefs: {'english': true},
        push: const SearchScreen(),
        act: () => t.enterText(find.byType(TextField), 'vitthal'));
  });
  testWidgets('08 favourites', (t) async {
    await shoot(t, '08-favourites', prefs: seeded, act: () => t.tap(find.text('आवडते').last));
  });
  testWidgets('09 presentation', (t) => shoot(t, '09-presentation',
      size: const Size(844, 390), push: const PresentationScreen(songId: 'tukaram-2')));
  testWidgets('11 saint gatha review', (t) => shoot(t, '11-gatha-601',
      push: const ReaderScreen(songId: 'tukaram-601')));
  testWidgets('12 sources', (t) => shoot(t, '12-sources', push: const SourcesScreen()));
  testWidgets('13 stotra tab', (t) async {
    await shoot(t, '13-stotra', act: () => t.tap(find.text('स्तोत्रे').last));
  });
  testWidgets('14 manache shlok', (t) => shoot(t, '14-manache-shlok',
      push: const ReaderScreen(songId: 'ramdas-manache-shlok')));
  testWidgets('15 home dark', (t) => shoot(t, '15-home-dark', prefs: {...seeded, 'themeMode': 'dark'}));
  testWidgets('16 manache dark', (t) => shoot(t, '16-manache-dark',
      prefs: {'themeMode': 'dark', 'verseFavourites': ['ramdas-manache-shlok#1']},
      push: const ReaderScreen(songId: 'ramdas-manache-shlok')));
  testWidgets('17 stotra dark', (t) async {
    await shoot(t, '17-stotra-dark', prefs: {'themeMode': 'dark'}, act: () => t.tap(find.text('स्तोत्रे').last));
  });
  testWidgets('18 favourites verses', (t) async {
    await shoot(t, '18-favourites-verses',
        prefs: {...seeded, 'verseFavourites': ['ramdas-manache-shlok#1', 'tukaram-2#0']},
        act: () => t.tap(find.text('आवडते').last));
  });
  testWidgets('19 verse actions', (t) async {
    await shoot(t, '19-verse-actions',
        push: const ReaderScreen(songId: 'tukaram-2'),
        act: () => t.longPress(find.textContaining('सुंदर तें ध्यान उभे विटेवरी ।').last));
  });
  testWidgets('20 report mistake', (t) async {
    await shoot(t, '20-report-mistake',
        push: const ReaderScreen(songId: 'tukaram-2'),
        act: () async {
          await t.longPress(find.textContaining('सुंदर तें ध्यान उभे विटेवरी ।').last);
          await t.pumpAndSettle();
          await t.tap(find.text('चूक कळवा'));
        });
  });
  testWidgets('10 reader night', (t) => shoot(t, '10-reader-night',
      prefs: {'night': true}, push: const ReaderScreen(songId: 'ar-ganpati-sukhakarta')));
}
