import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Definição de um tema de cor do app.
class AppThemeOption {
  final String id;
  final String name;
  final Color seed;
  final bool premium;

  const AppThemeOption({
    required this.id,
    required this.name,
    required this.seed,
    this.premium = false,
  });
}

class AppThemes {
  AppThemes._();

  // Cores base do design premium (dark) — fundo quase preto com superfícies
  // levemente elevadas para criar profundidade por camadas.
  static const Color darkBackground = Color(0xFF0B0B0F);
  static const Color darkSurface = Color(0xFF17171C);
  static const Color darkSurfaceHigh = Color(0xFF202028);

  static const Color lightBackground = Color(0xFFF4F5F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceHigh = Color(0xFFFFFFFF);

  /// Gradiente de marca derivado da cor seed (usado em destaques premium).
  static LinearGradient brandGradient(Color seed) {
    final hsl = HSLColor.fromColor(seed);
    final lighter = hsl
        .withLightness((hsl.lightness + 0.10).clamp(0.0, 1.0))
        .withSaturation((hsl.saturation + 0.05).clamp(0.0, 1.0))
        .toColor();
    final deeper =
        hsl.withLightness((hsl.lightness - 0.12).clamp(0.0, 1.0)).toColor();
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [lighter, deeper],
    );
  }

  /// Sombra suave para dar profundidade premium aos cards.
  static List<BoxShadow> softShadow(Brightness brightness, {Color? tint}) {
    if (brightness == Brightness.dark) {
      return [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];
    }
    return [
      BoxShadow(
        color: (tint ?? const Color(0xFF1B1B3A)).withValues(alpha: 0.08),
        blurRadius: 24,
        offset: const Offset(0, 12),
      ),
    ];
  }

  /// Tema padrão grátis (dark) — roxo.
  static const String defaultDarkId = 'default_dark';
  static const String defaultLightId = 'default_light';

  /// Lista de todos os temas disponíveis.
  static const List<AppThemeOption> all = [
    AppThemeOption(id: defaultDarkId, name: 'Padrão Dark', seed: Color(0xFF6C63FF)),
    AppThemeOption(id: defaultLightId, name: 'Padrão Light', seed: Color(0xFF3B82F6)),
    AppThemeOption(id: 'forest', name: 'Forest', seed: Color(0xFF2D6A4F), premium: true),
    AppThemeOption(id: 'sunset', name: 'Sunset', seed: Color(0xFFF4845F), premium: true),
    AppThemeOption(id: 'ocean', name: 'Ocean', seed: Color(0xFF0077B6), premium: true),
    AppThemeOption(id: 'candy', name: 'Candy', seed: Color(0xFFF72585), premium: true),
    AppThemeOption(id: 'midnight', name: 'Midnight', seed: Color(0xFF03045E), premium: true),
  ];

  static AppThemeOption byId(String id) {
    return all.firstWhere(
      (t) => t.id == id,
      orElse: () => all.first,
    );
  }

  static List<AppThemeOption> premiumThemes =
      all.where((t) => t.premium).toList();

  /// Constrói o ThemeData escuro a partir de uma cor seed.
  static ThemeData darkTheme(Color seed) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    ).copyWith(
      surface: darkSurface,
      surfaceContainerHighest: darkSurfaceHigh,
      primary: seed,
    );

    return _build(
        colorScheme, darkBackground, darkSurfaceHigh, Brightness.dark);
  }

  /// Constrói o ThemeData claro a partir de uma cor seed.
  static ThemeData lightTheme(Color seed) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    ).copyWith(
      surface: lightSurface,
      surfaceContainerHighest: const Color(0xFFEDEEF4),
      primary: seed,
    );

    return _build(
        colorScheme, lightBackground, lightSurface, Brightness.light);
  }

  static ThemeData _build(
    ColorScheme colorScheme,
    Color background,
    Color surface,
    Brightness brightness,
  ) {
    final isDark = brightness == Brightness.dark;
    final baseText = GoogleFonts.interTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    );
    final textTheme = baseText.copyWith(
      headlineLarge: baseText.headlineLarge
          ?.copyWith(letterSpacing: -0.8, fontWeight: FontWeight.w800),
      headlineMedium: baseText.headlineMedium
          ?.copyWith(letterSpacing: -0.6, fontWeight: FontWeight.w800),
      headlineSmall: baseText.headlineSmall
          ?.copyWith(letterSpacing: -0.4, fontWeight: FontWeight.w800),
      titleLarge: baseText.titleLarge?.copyWith(letterSpacing: -0.3),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: isDark ? darkSurface : lightSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.inter(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.primary
                : colorScheme.onSurface.withValues(alpha: 0.6),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? colorScheme.primary
                : colorScheme.onSurface.withValues(alpha: 0.55),
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? darkSurfaceHigh : const Color(0xFFEDEEF4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? darkSurface : lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.onSurface.withValues(alpha: 0.07),
      ),
    );
  }
}
