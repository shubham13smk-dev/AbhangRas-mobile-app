/// Data models for the offline library (assets/data/library.json).
library;

enum SongType { abhang, aarti, stotra }

class Saint {
  final String id, mr, en, placeMr, placeEn;
  const Saint(this.id, this.mr, this.en, this.placeMr, this.placeEn);

  factory Saint.fromJson(Map<String, dynamic> j) =>
      Saint(j['id'], j['mr'], j['en'], j['placeMr'] ?? '', j['placeEn'] ?? '');

  // Content is always shown in Marathi; the EN toggle only changes UI labels.
  String get name => mr;
  String get place => placeMr;

  /// First Devanagari syllable, used for the round avatar.
  String get initial {
    final n = mr.replaceFirst(RegExp(r'^(संत|समर्थ) '), '');
    final chars = n.runes.map(String.fromCharCode).toList();
    final buf = StringBuffer(chars.first);
    // Attach following combining marks (matras, halant + consonant).
    for (var i = 1; i < chars.length; i++) {
      final c = chars[i].codeUnitAt(0);
      final isMark = (c >= 0x093E && c <= 0x094F) || c == 0x0902 || c == 0x0901;
      final afterHalant = chars[i - 1].codeUnitAt(0) == 0x094D;
      if (isMark || afterHalant) {
        buf.write(chars[i]);
      } else {
        break;
      }
    }
    return buf.toString();
  }
}

class Deity {
  final String id, mr, en;
  final List<int> days; // DateTime.weekday values (1 = Monday)
  const Deity(this.id, this.mr, this.en, this.days);

  factory Deity.fromJson(Map<String, dynamic> j) =>
      Deity(j['id'], j['mr'], j['en'], List<int>.from(j['days'] ?? const []));

  String get name => mr;
}

class Verse {
  final String mr, en;
  final String? meaningMr, meaningEn;
  final bool refrain;
  const Verse(this.mr, this.en, this.meaningMr, this.meaningEn, this.refrain);

  factory Verse.fromJson(Map<String, dynamic> j) =>
      Verse(j['mr'], j['en'] ?? j['mr'], j['mMr'], j['mEn'], j['refrain'] == true);

  String get text => mr;
  String? get meaning => meaningMr ?? meaningEn;
  bool get hasMeaning => meaningMr != null || meaningEn != null;
}

class WordMeaning {
  final String word, meaning;
  const WordMeaning(this.word, this.meaning);
  factory WordMeaning.fromJson(Map<String, dynamic> j) => WordMeaning(j['w'], j['m']);
}

/// An abhang or an aarti.
class Song {
  final String id;
  final SongType type;
  final String? saintId, deityId;
  final int? number;
  final String titleMr, titleEn, topicMr, topicEn;

  /// For stotras: the work this piece belongs to (e.g. मनाचे श्लोक, मारुती स्तोत्रे).
  final String? workMr, workEn;
  final List<Verse> verses;
  final List<WordMeaning> words;

  /// True when the text has not yet been proofread against a printed edition.
  final bool needsReview;

  /// Index into [Library.sources] for attribution.
  final int sourceIndex;

  Song({
    required this.id,
    required this.type,
    this.saintId,
    this.deityId,
    this.number,
    required this.titleMr,
    required this.titleEn,
    required this.topicMr,
    required this.topicEn,
    this.workMr,
    this.workEn,
    required this.verses,
    required this.words,
    this.needsReview = false,
    this.sourceIndex = 0,
  });

  // Search keys are built lazily, on the first search, to keep start-up fast.
  late final String searchTitle = normalizeForSearch('$titleMr $titleEn');
  late final String searchText = normalizeForSearch(
      [topicMr, topicEn, ...verses.map((v) => '${v.mr} ${v.en}')].join(' '));

  factory Song.fromJson(Map<String, dynamic> j, {int sourceIndex = 0}) => Song(
        id: j['id'],
        type: switch (j['type']) {
          'aarti' => SongType.aarti,
          'stotra' => SongType.stotra,
          _ => SongType.abhang,
        },
        workMr: j['workMr'],
        workEn: j['workEn'],
        saintId: j['saint'],
        deityId: j['deity'],
        number: j['num'],
        titleMr: j['titleMr'],
        titleEn: j['titleEn'],
        topicMr: j['topicMr'] ?? '',
        topicEn: j['topicEn'] ?? '',
        verses: (j['verses'] as List).map((v) => Verse.fromJson(v)).toList(),
        words: ((j['words'] ?? const []) as List).map((w) => WordMeaning.fromJson(w)).toList(),
        needsReview: j['review'] == true,
        sourceIndex: sourceIndex,
      );

  String get title => titleMr;
  String get topic => topicMr;
  bool get isAarti => type == SongType.aarti;
  bool get isAbhang => type == SongType.abhang;
  bool get isStotra => type == SongType.stotra;
  String? get work => workMr;
  bool get hasMeaning => verses.any((v) => v.hasMeaning) || words.isNotEmpty;
}

/// Where a set of texts came from (shown on the Sources screen).
class ContentSource {
  final String name, license;
  final String? url, licenseUrl, retrieved;
  final int count;
  const ContentSource(
      {required this.name, required this.license, this.url, this.licenseUrl, this.retrieved, this.count = 0});

  factory ContentSource.fromJson(Map<String, dynamic>? j, int count) => ContentSource(
        name: j?['name'] ?? 'AbhangRas',
        license: j?['license'] ?? '',
        url: j?['url'],
        licenseUrl: j?['licenseUrl'],
        retrieved: j?['retrieved'],
        count: count,
      );
}

/// Lower-cases and strips punctuation/spaces; folds common English spelling
/// variants (vitthal / vithal / withal) so search is forgiving.
String normalizeForSearch(String s) {
  var t = s.toLowerCase().replaceAll(RegExp(r'[\s|।॥.,\-–—·]+'), '');
  t = t
      .replaceAll('th', 't')
      .replaceAll('dh', 'd')
      .replaceAll('kh', 'k')
      .replaceAll('bh', 'b')
      .replaceAll('w', 'v')
      .replaceAll('oo', 'u')
      .replaceAll('ee', 'i')
      .replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);
  return t;
}

class Playlist {
  final String id;
  String name;
  final List<String> songIds;
  Playlist(this.id, this.name, this.songIds);

  factory Playlist.fromJson(Map<String, dynamic> j) =>
      Playlist(j['id'], j['name'], List<String>.from(j['songs']));
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'songs': songIds};
}
