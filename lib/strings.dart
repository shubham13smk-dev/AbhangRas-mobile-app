/// UI strings for Marathi and English mode.
class S {
  final bool en;
  const S(this.en);

  String _(String mr, String english) => en ? english : mr;

  String get appName => _('अभंगरस', 'AbhangRas');
  String get greeting => _('राम कृष्ण हरि 🙏', 'Ram Krishna Hari 🙏');
  String get tabHome => _('मुख्य', 'Home');
  String get tabAbhang => _('अभंग', 'Abhang');
  String get tabAarti => _('आरती', 'Aarti');
  String get tabSaved => _('आवडते', 'Saved');
  String get tabStotra => _('स्तोत्रे', 'Stotras');
  String get stotra => _('स्तोत्र', 'Stotra');
  String get stotraLibrary => _('स्तोत्रे व श्लोक', 'Stotras & shlokas');
  String get stotraIntro =>
      _('समर्थ रामदास स्वामींचे श्लोक, स्तोत्रे व पदे', 'Shlokas, stotras and verses of Samarth Ramdas');
  String pieces(int n) => _('${mr(n)} भाग', '$n parts');
  String shlokas(int n) => _('${mr(n)} श्लोक', '$n verses');

  String get verseOfDay => _('आजचा अभंग', 'Abhang of the day');
  String get saints => _('संत', 'Saints');
  String get seeAll => _('सर्व पहा', 'See all');
  String get todaysAarti => _('आजची आरती', "Today's aarti");
  String get recentlyRead => _('अलीकडे वाचलेले', 'Recently read');
  String get nothingRecent => _('अजून काही वाचले नाही', 'Nothing read yet');

  String get abhangLibrary => _('अभंग संग्रह', 'Abhang library');
  String get aartiLibrary => _('आरती संग्रह', 'Aarti library');
  String get all => _('सर्व', 'All');
  String abhangCount(int n) => _('${mr(n)} अभंग उपलब्ध', '$n abhangs');
  String aartiCount(int n) => _('${mr(n)} आरत्या · पूर्णपणे ऑफलाइन', '$n aartis · fully offline');
  String verses(int n) => _('${mr(n)} चरण', '$n verses');

  String get search => _('शोधा', 'Search');
  String get searchHint => _('अभंग, आरती, संत शोधा…', 'Search abhang, aarti, saint…');
  String get cancel => _('रद्द', 'Cancel');
  String get topResults => _('शोध परिणाम', 'Results');
  String get recentSearches => _('अलीकडील शोध', 'Recent searches');
  String get noResults => _('काहीही सापडले नाही', 'No results found');

  String get abhang => _('अभंग', 'Abhang');
  String get meaning => _('अर्थ', 'Meaning');
  String get wordMeanings => _('शब्दार्थ', 'Word meanings');
  String get verse => _('चरण', 'Verse');
  String get refrain => _('धृपद', 'Refrain');
  String get meaningSoon => _('या रचनेचा अर्थ लवकरच उपलब्ध होईल.', 'Meaning for this text is coming soon.');
  String get smaller => _('लहान', 'Smaller');
  String get larger => _('मोठे', 'Larger');
  String get night => _('रात्र', 'Night');
  String get present => _('सादरीकरण', 'Present');
  String get addToPlaylist => _('संचात जोडा', 'Add to playlist');

  String get saved => _('जतन केलेले', 'Saved');
  String get playlists => _('संच', 'Playlists');
  String get newPlaylist => _('नवीन संच', 'New playlist');
  String get playlistName => _('संचाचे नाव', 'Playlist name');
  String get create => _('तयार करा', 'Create');
  String get delete => _('काढून टाका', 'Delete');
  String items(int n) => _('${mr(n)} रचना', '$n items');
  String get noFavourites =>
      _('अभंग वाचताना ♡ दाबा, ते इथे दिसतील.', 'Tap ♡ while reading to save it here.');
  String get emptyPlaylist => _('हा संच रिकामा आहे.', 'This playlist is empty.');

  String get sources => _('स्रोत', 'Sources');
  String get sourcesIntro => _(
      'येथील सर्व मजकूर तुमच्या फोनवरच साठवलेला आहे. तो खालील स्रोतांमधून घेतला आहे.',
      'All text in this app is stored on your phone. It comes from the sources below.');
  String get needsReview => _('मुद्रितशोधन बाकी — छापील आवृत्तीशी पडताळणी व्हायची आहे.',
      'Not yet proofread against a printed edition.');
  String textsCount(int n) => _('${mr(n)} रचना', '$n texts');
  String retrievedOn(String d) => _('घेतले: $d', 'Retrieved: $d');
  String get pictures => _('चित्रे', 'Pictures');
  String get licence => _('परवाना', 'Licence');
  String get fontsCredit => _('फॉन्ट: Mukta (Ek Type) व Tiro Devanagari Marathi (Tiro Typeworks) — SIL Open Font License.',
      'Fonts: Mukta (Ek Type) and Tiro Devanagari Marathi (Tiro Typeworks) — SIL Open Font License.');
  String get darkMode => _('गडद रंगसंगती', 'Dark mode');
  String get lightMode => _('फिकट रंगसंगती', 'Light mode');
  String verseN(int n) => _('श्लोक ${mr(n)}', 'Verse $n');
  String charanN(int n) => _('चरण ${mr(n)}', 'Verse $n');
  String get copy => _('कॉपी करा', 'Copy');
  String get copied => _('कॉपी झाले', 'Copied');
  String get share => _('शेअर करा', 'Share');
  String get saveVerse => _('जतन करा', 'Save');
  String get unsaveVerse => _('जतन काढा', 'Remove');
  String get presentFromHere => _('येथून सादर करा', 'Present from here');
  String get jumpTo => _('क्रमांकावर जा', 'Go to number');
  String jumpHint(int max) => _('१ ते ${mr(max)}', '1 to $max');
  String get go => _('जा', 'Go');
  String get savedVerses => _('जतन केलेले श्लोक', 'Saved verses');
  String get reportMistake => _('चूक कळवा', 'Report a mistake');
  String get currentText => _('सध्याचा मजकूर', 'Current text');
  String get suggestedFix => _('योग्य मजकूर', 'Correct text');
  String get suggestedFixHint => _('चुकीचा शब्द दुरुस्त करून लिहा', 'Edit the text to fix the mistake');
  String get reportNote => _('टीप (ऐच्छिक)', 'Note (optional)');
  String get reportNoteHint => _('उदा. संदर्भ: शासकीय गाथा पृष्ठ ...', 'e.g. source: printed Gatha, page …');
  String get sendEmail => _('ईमेलने पाठवा', 'Send by email');
  String reportPrivacy(String email) =>
      _('तुमच्या ईमेलमधून $email वर पाठवले जाईल.', 'Opens your email app to send this to $email.');
  String noEmailApp(String email) => _(
      'ईमेल उघडता आले नाही. अहवाल कॉपी केला आहे — कृपया $email वर पाठवा.',
      "Couldn't open an email app. The report is copied — please send it to $email.");
  String get previous => _('मागील', 'Previous');
  String get next => _('पुढील', 'Next');
  String verseOf(int i, int n) => _('चरण ${mr(i)} / ${mr(n)}', 'Verse $i / $n');

  /// Converts digits to Devanagari numerals.
  static String mr(int n) {
    const d = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    return n.toString().split('').map((c) => d[int.parse(c)]).join();
  }

  String num(int n) => en ? '$n' : mr(n);
}
