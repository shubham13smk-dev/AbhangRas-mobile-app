import 'package:material_ui/material_ui.dart';

/// Brand colours that look right in both themes (gradients, flame icon, presentation mode).
class Brand {
  static const maroon = Color(0xFF7A1F1F);
  static const saffron = Color(0xFFC2410C);
  static const gold = Color(0xFFE8B77A);
  static const cream = Color(0xFFFFF5E6); // text on brand gradients
}

/// Theme-aware colours. Read with `context.pal` so widgets rebuild when the theme changes.
@immutable
class Palette extends ThemeExtension<Palette> {
  final Color cream; // page background
  final Color paper; // reader background
  final Color card; // cards, list tiles, bottom bars
  final Color sand; // chips, segmented control track
  final Color peach; // soft highlight tiles
  final Color line; // dividers, card borders
  final Color ink; // primary text
  final Color text2; // secondary body text
  final Color brown; // tertiary text
  final Color muted; // hints, captions
  final Color maroon; // accent: headings, selected states
  final Color onMaroon; // text on accent backgrounds
  final Color saffron; // links, active tab
  final Color gold;
  final bool dark;

  const Palette({
    required this.cream,
    required this.paper,
    required this.card,
    required this.sand,
    required this.peach,
    required this.line,
    required this.ink,
    required this.text2,
    required this.brown,
    required this.muted,
    required this.maroon,
    required this.onMaroon,
    required this.saffron,
    required this.gold,
    required this.dark,
  });

  static const light = Palette(
    cream: Color(0xFFFBF5EC),
    paper: Color(0xFFFFF9F0),
    card: Color(0xFFFFFFFF),
    sand: Color(0xFFF3E6D3),
    peach: Color(0xFFFDEBD3),
    line: Color(0xFFEFE3D2),
    ink: Color(0xFF2B1D14),
    text2: Color(0xFF4A3527),
    brown: Color(0xFF6B4E3A),
    muted: Color(0xFF9A8573),
    maroon: Color(0xFF7A1F1F),
    onMaroon: Color(0xFFFFF5E6),
    saffron: Color(0xFFC2410C),
    gold: Color(0xFFE8B77A),
    dark: false,
  );

  static const darkPalette = Palette(
    cream: Color(0xFF15100D),
    paper: Color(0xFF18120E),
    card: Color(0xFF221914),
    sand: Color(0xFF2E231C),
    peach: Color(0xFF3A281B),
    line: Color(0xFF3A2D24),
    ink: Color(0xFFF3E6D6),
    text2: Color(0xFFE2D2C0),
    brown: Color(0xFFCDB5A0),
    muted: Color(0xFF9C8878),
    maroon: Color(0xFFEFAE82),
    onMaroon: Color(0xFF2B1D14),
    saffron: Color(0xFFF2925A),
    gold: Color(0xFFE8B77A),
    dark: true,
  );

  /// A soft pastel tile colour, toned down for dark mode.
  Color tile(Color pastel) => dark ? Color.lerp(card, pastel, 0.14)! : pastel;

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) =>
      other is Palette && t >= .5 ? other : this;
}

extension PaletteContext on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
}

ThemeData buildTheme({bool dark = false}) {
  final p = dark ? Palette.darkPalette : Palette.light;
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Mukta',
    brightness: dark ? Brightness.dark : Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Brand.maroon,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: p.maroon,
      onPrimary: p.onMaroon,
      secondary: p.saffron,
      surface: p.cream,
      onSurface: p.ink,
    ),
    scaffoldBackgroundColor: p.cream,
    extensions: [p],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: p.cream,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.ink,
      elevation: 0,
      titleTextStyle:
          TextStyle(fontFamily: 'Mukta', fontSize: 18, fontWeight: FontWeight.w600, color: p.ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.card,
      indicatorColor: p.peach,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontFamily: 'Mukta',
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
            color: s.contains(WidgetState.selected) ? p.saffron : p.muted,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? p.saffron : p.muted,
          )),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.cream, surfaceTintColor: Colors.transparent),
    dialogTheme: DialogThemeData(backgroundColor: p.card, surfaceTintColor: Colors.transparent),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.ink,
      contentTextStyle: TextStyle(fontFamily: 'Mukta', color: p.cream),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
  );
}

/// Lyrics font: Tiro Devanagari Marathi (lyrics are always shown in Marathi).
TextStyle lyricStyle({required double scale, required Color color}) => TextStyle(
      fontFamily: 'Tiro',
      fontSize: 22 * scale,
      height: 1.7,
      color: color,
    );
