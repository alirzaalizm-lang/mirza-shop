import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';

/// Ready-made themes (spec §8.7) and primary colour choices (§12.3).
class ThemePreset {
  final String id;
  final String fa;
  final String en;
  final int primary;
  final int neon;
  final int button;
  final int card;
  final int searchBar;
  final int background;
  const ThemePreset(this.id, this.fa, this.en,
      {required this.primary,
      required this.neon,
      required this.button,
      required this.card,
      required this.searchBar,
      required this.background});
}

class ThemePresets {
  ThemePresets._();
  static const List<ThemePreset> all = [
    ThemePreset('neon_blue', 'آبی نئونی', 'Neon Blue',
        primary: 0xFF00E5FF, neon: 0xFF00E5FF, button: 0xFF00B8D4, card: 0xFF1E1E24, searchBar: 0xFF1E1E24, background: 0xFF121212),
    ThemePreset('cyber_dark', 'سایبر دارک', 'Cyber Dark',
        primary: 0xFFFF2BD6, neon: 0xFF00F0FF, button: 0xFFB000FF, card: 0xFF17142A, searchBar: 0xFF1C1833, background: 0xFF0B0A14),
    ThemePreset('glass_black', 'شیشه‌ای مشکی', 'Glass Black',
        primary: 0xFFE0E0E0, neon: 0xFFFFFFFF, button: 0xFF9E9E9E, card: 0xFF1A1A1A, searchBar: 0xFF202020, background: 0xFF000000),
    ThemePreset('purple_night', 'شب بنفش', 'Purple Night',
        primary: 0xFFB388FF, neon: 0xFFD500F9, button: 0xFF7C4DFF, card: 0xFF1F1530, searchBar: 0xFF231938, background: 0xFF120B1C),
    ThemePreset('emerald', 'زمردی', 'Emerald',
        primary: 0xFF00E676, neon: 0xFF1DE9B6, button: 0xFF00C853, card: 0xFF142420, searchBar: 0xFF172B26, background: 0xFF0B1512),
    ThemePreset('neon_green', 'سبز نئونی', 'Neon Green',
        primary: 0xFF39FF14, neon: 0xFF39FF14, button: 0xFF2BD80F, card: 0xFF1A2118, searchBar: 0xFF1D251B, background: 0xFF101410),
    ThemePreset('neon_red', 'قرمز نئونی', 'Neon Red',
        primary: 0xFFFF1744, neon: 0xFFFF5252, button: 0xFFD50000, card: 0xFF261719, searchBar: 0xFF2A191C, background: 0xFF140B0C),
  ];

  static ThemePreset byId(String id) => all.firstWhere((p) => p.id == id, orElse: () => all.first);

  /// Quick primary colour swatches (§12.3) – the last tile opens a picker.
  static const List<int> swatches = [
    0xFF00E5FF, // neon blue
    0xFF39FF14, // neon green
    0xFFB388FF, // purple
    0xFFFF1744, // red
    0xFFFFD600, // gold
    0xFFFF6D00, // orange
    0xFFFF2BD6, // pink
    0xFF2979FF, // blue
    0xFF1DE9B6, // teal
    0xFFFFFFFF, // white
  ];
}

/// Fonts bundled with the app (spec §12.5 Persian font).
class AppFonts {
  AppFonts._();
  static const List<(String, String)> all = [
    ('Vazirmatn', 'وزیرمتن'),
    ('Sahel', 'ساحل'),
    ('Samim', 'صمیم'),
    ('Shabnam', 'شبنم'),
  ];
}

/// Extra colours that Material's ColorScheme has no slot for.
@immutable
class MirzaColors extends ThemeExtension<MirzaColors> {
  final Color neon;
  final Color card;
  final Color searchBar;
  final Color button;
  final Color background;
  final Color success;
  final Color warning;
  final Color error;
  final bool glow;
  final bool glass;
  final bool animations;
  final bool storeMode;

  const MirzaColors({
    required this.neon,
    required this.card,
    required this.searchBar,
    required this.button,
    required this.background,
    required this.success,
    required this.warning,
    required this.error,
    required this.glow,
    required this.glass,
    required this.animations,
    required this.storeMode,
  });

  Duration get fast => animations ? const Duration(milliseconds: 220) : Duration.zero;
  Duration get medium => animations ? const Duration(milliseconds: 280) : Duration.zero;

  List<BoxShadow> glowShadow([double strength = 1]) => glow
      ? [
          BoxShadow(color: neon.withValues(alpha: 0.35 * strength), blurRadius: 18 * strength, spreadRadius: 0.5),
        ]
      : const [];

  @override
  MirzaColors copyWith({Color? neon, Color? card, bool? storeMode}) => MirzaColors(
        neon: neon ?? this.neon,
        card: card ?? this.card,
        searchBar: searchBar,
        button: button,
        background: background,
        success: success,
        warning: warning,
        error: error,
        glow: glow,
        glass: glass,
        animations: animations,
        storeMode: storeMode ?? this.storeMode,
      );

  @override
  MirzaColors lerp(ThemeExtension<MirzaColors>? other, double t) {
    if (other is! MirzaColors) return this;
    return MirzaColors(
      neon: Color.lerp(neon, other.neon, t)!,
      card: Color.lerp(card, other.card, t)!,
      searchBar: Color.lerp(searchBar, other.searchBar, t)!,
      button: Color.lerp(button, other.button, t)!,
      background: Color.lerp(background, other.background, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      glow: t < 0.5 ? glow : other.glow,
      glass: t < 0.5 ? glass : other.glass,
      animations: t < 0.5 ? animations : other.animations,
      storeMode: t < 0.5 ? storeMode : other.storeMode,
    );
  }
}

extension MirzaThemeX on BuildContext {
  MirzaColors get mz => Theme.of(this).extension<MirzaColors>()!;
  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
}

/// Builds the Material 3 theme from the user's settings.
class AppTheme {
  AppTheme._();

  static Color _darken(Color c, double lightness) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness(lightness.clamp(0.0, 1.0)).toColor();
  }

  static FontWeight _weight(int w) {
    switch (w) {
      case 300:
        return FontWeight.w300;
      case 500:
        return FontWeight.w500;
      case 700:
        return FontWeight.w700;
      default:
        return FontWeight.w400;
    }
  }

  static ThemeData build(AppSettings s, Brightness platformBrightness) {
    final mode = s.themeMode;
    final isReading = mode == AppThemeMode.reading;
    final dark = mode == AppThemeMode.dark || (mode == AppThemeMode.system && platformBrightness == Brightness.dark);

    var primary = Color(s.primaryColor);
    var neon = Color(s.neonColor);
    var button = Color(s.buttonColor);
    Color bg;
    Color card;
    Color search;
    Color onSurface;
    if (isReading) {
      // Warm, low blue-light palette for long use (spec §25.7, Pro §10).
      bg = const Color(0xFFF3EAD7);
      card = const Color(0xFFFBF5E8);
      search = const Color(0xFFEFE3CC);
      onSurface = const Color(0xFF3B3024);
      primary = _darken(primary, 0.32);
      neon = _darken(neon, 0.38);
      button = _darken(button, 0.34);
    } else if (dark) {
      bg = s.backgroundColor != 0 ? Color(s.backgroundColor) : const Color(0xFF121212);
      card = Color(s.cardColor);
      search = Color(s.searchBarColor);
      onSurface = const Color(0xFFECEFF4);
    } else {
      bg = const Color(0xFFF4F6FA);
      card = Colors.white;
      search = const Color(0xFFFFFFFF);
      onSurface = const Color(0xFF14161C);
      // Neon colours are too bright on white – use a deeper tone.
      primary = HSLColor.fromColor(primary).lightness > 0.45 ? _darken(primary, 0.40) : primary;
      neon = HSLColor.fromColor(neon).lightness > 0.45 ? _darken(neon, 0.42) : neon;
      button = HSLColor.fromColor(button).lightness > 0.45 ? _darken(button, 0.40) : button;
    }
    final brightness = (dark && !isReading) ? Brightness.dark : Brightness.light;
    final onPrimary = primary.computeLuminance() > 0.45 ? Colors.black : Colors.white;
    final onButton = button.computeLuminance() > 0.45 ? Colors.black : Colors.white;

    final scheme = ColorScheme.fromSeed(seedColor: primary, brightness: brightness).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      secondary: neon,
      onSecondary: neon.computeLuminance() > 0.45 ? Colors.black : Colors.white,
      surface: card,
      onSurface: onSurface,
      error: Color(s.errorColor),
      surfaceContainerHighest: Color.alphaBlend(onSurface.withValues(alpha: 0.06), card),
      surfaceContainerHigh: Color.alphaBlend(onSurface.withValues(alpha: 0.04), card),
      surfaceContainer: Color.alphaBlend(onSurface.withValues(alpha: 0.03), card),
      surfaceContainerLow: card,
      outline: onSurface.withValues(alpha: 0.25),
      outlineVariant: onSurface.withValues(alpha: 0.12),
    );

    final weight = _weight(s.fontWeight);
    final base = ThemeData(brightness: brightness, useMaterial3: true, fontFamily: s.fontFamily);
    final textTheme = base.textTheme
        .apply(bodyColor: onSurface, displayColor: onSurface, fontFamily: s.fontFamily)
        .copyWith(
          bodyLarge: base.textTheme.bodyLarge?.copyWith(fontWeight: weight, color: onSurface, fontFamily: s.fontFamily),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(fontWeight: weight, color: onSurface, fontFamily: s.fontFamily),
          bodySmall: base.textTheme.bodySmall
              ?.copyWith(fontWeight: weight, color: onSurface.withValues(alpha: 0.7), fontFamily: s.fontFamily),
        );

    final radius = BorderRadius.circular(18);
    final ext = MirzaColors(
      neon: neon,
      card: card,
      searchBar: search,
      button: button,
      background: bg,
      success: Color(s.successColor),
      warning: Color(s.warningColor),
      error: Color(s.errorColor),
      glow: s.neonGlowEnabled && !isReading,
      glass: !isReading,
      animations: s.animationsEnabled,
      storeMode: s.storeMode,
    );
    final big = s.storeMode;

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      textTheme: textTheme,
      extensions: [ext],
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: onSurface,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontFamily: s.fontFamily),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: button,
          foregroundColor: onButton,
          minimumSize: Size(64, big ? 60 : 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: TextStyle(fontFamily: s.fontFamily, fontWeight: FontWeight.w700, fontSize: big ? 18 : 15),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: Size(64, big ? 60 : 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: neon,
          minimumSize: Size(64, big ? 60 : 48),
          side: BorderSide(color: neon.withValues(alpha: 0.6)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: TextStyle(fontFamily: s.fontFamily, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: neon,
          textStyle: TextStyle(fontFamily: s.fontFamily, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: button,
        foregroundColor: onButton,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        extendedTextStyle: TextStyle(fontFamily: s.fontFamily, fontWeight: FontWeight.w700),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Color.alphaBlend(onSurface.withValues(alpha: 0.04), card),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: onSurface.withValues(alpha: 0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: neon, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Color(s.errorColor)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Color(s.errorColor), width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: onSurface.withValues(alpha: 0.12)),
        labelStyle: TextStyle(fontFamily: s.fontFamily, color: onSurface),
        selectedColor: neon.withValues(alpha: 0.22),
        checkmarkColor: neon,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color.alphaBlend(neon.withValues(alpha: 0.12), card),
        contentTextStyle: TextStyle(fontFamily: s.fontFamily, color: onSurface, fontSize: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: neon.withValues(alpha: 0.5)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Color.alphaBlend(onSurface.withValues(alpha: 0.03), card).withValues(alpha: 0.92),
        indicatorColor: neon.withValues(alpha: 0.22),
        surfaceTintColor: Colors.transparent,
        height: big ? 76 : 68,
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontFamily: s.fontFamily, fontSize: 12)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: neon.withValues(alpha: 0.22),
        selectedIconTheme: IconThemeData(color: neon),
        selectedLabelTextStyle: TextStyle(fontFamily: s.fontFamily, color: neon, fontWeight: FontWeight.w700),
        unselectedLabelTextStyle: TextStyle(fontFamily: s.fontFamily, color: onSurface.withValues(alpha: 0.7)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: neon,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? neon : null),
        trackColor: WidgetStateProperty.resolveWith(
            (st) => st.contains(WidgetState.selected) ? neon.withValues(alpha: 0.35) : null),
      ),
      sliderTheme: SliderThemeData(activeTrackColor: neon, thumbColor: neon, inactiveTrackColor: neon.withValues(alpha: 0.2)),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: neon),
      dividerTheme: DividerThemeData(color: onSurface.withValues(alpha: 0.08), space: 1),
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: TextStyle(fontFamily: s.fontFamily, color: onSurface),
      ),
      tooltipTheme: TooltipThemeData(textStyle: TextStyle(fontFamily: s.fontFamily, color: Colors.white, fontSize: 12)),
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        for (final p in TargetPlatform.values)
          p: s.animationsEnabled ? const _FadeSlideBuilder() : const _NoTransitionBuilder(),
      }),
    );
  }
}

class _NoTransitionBuilder extends PageTransitionsBuilder {
  const _NoTransitionBuilder();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation, Widget child) =>
      child;
}

/// Smooth fade + slight slide between pages (spec §4.10, §8.3).
class _FadeSlideBuilder extends PageTransitionsBuilder {
  const _FadeSlideBuilder();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}
