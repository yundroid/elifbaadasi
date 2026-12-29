import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Elif-Ba Adası renk paleti.
abstract final class AppColors {
  static const ocean = Color(0xFF1CA3EC);
  static const oceanDeep = Color(0xFF0E7490);
  static const sand = Color(0xFFFEF3C7);
  static const sandDark = Color(0xFFFDE68A);
  static const wood = Color(0xFF92400E);
  static const woodLight = Color(0xFFB45309);
  static const gold = Color(0xFFF59E0B);
  static const goldLight = Color(0xFFFBBF24);
  static const success = Color(0xFF10B981);
  static const error = Color(0xFFEF4444);
  static const ink = Color(0xFF3B2410);
  static const fog = Color(0xFFCBD5E1);
  static const white = Color(0xFFFFFFFF);

  /// Çocukların dikkatini çeken canlı renkler (oyun kutuları için).
  static const vivid = [
    Color(0xFFFF5A5F), // kırmızı
    Color(0xFFFF9F1C), // turuncu
    Color(0xFF2EC4B6), // turkuaz
    Color(0xFF3A86FF), // mavi
    Color(0xFF8338EC), // mor
    Color(0xFFFF4D9D), // pembe
    Color(0xFF06D6A0), // yeşil
    Color(0xFFFFBE0B), // sarı
  ];

  static Color vividFor(Object key) => vivid[key.hashCode.abs() % vivid.length];

  /// Rengin koyu tonu (gölge ve kenar için).
  static Color deep(Color c) => Color.lerp(c, const Color(0xFF000000), 0.28)!;
}

abstract final class AppRadii {
  static const double card = 24;
  static final BorderRadius cardRadius = BorderRadius.circular(card);
}

/// Yumuşak, katmanlı "2.5D" gölge.
List<BoxShadow> softShadow([Color color = const Color(0x55000000)]) => [
  BoxShadow(color: color, blurRadius: 0, offset: const Offset(0, 6)),
  BoxShadow(
    color: color.withValues(alpha: 0.25),
    blurRadius: 18,
    offset: const Offset(0, 10),
  ),
];

class AppTheme {
  AppTheme._();

  /// Harekeli Arapça metin stili. Hareke kırpılmasını önlemek için geniş
  /// satır yüksekliği (1.8–2.2) kullanılır.
  static TextStyle arabic({
    double fontSize = 48,
    Color color = AppColors.ink,
    FontWeight fontWeight = FontWeight.w400,
    double height = 2.0,
    List<Shadow>? shadows,
  }) {
    return GoogleFonts.scheherazadeNew(
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      height: height,
      shadows: shadows,
    );
  }

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.ocean,
        primary: AppColors.oceanDeep,
        secondary: AppColors.gold,
        surface: AppColors.sand,
        error: AppColors.error,
      ),
      scaffoldBackgroundColor: AppColors.sand,
    );

    final textTheme = GoogleFonts.nunitoTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

    return base.copyWith(
      textTheme: textTheme.copyWith(
        headlineLarge: textTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.w900,
        ),
        headlineMedium: textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w900,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        titleMedium: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.white,
        titleTextStyle: GoogleFonts.nunito(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          color: AppColors.white,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.sand,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.cardRadius),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? AppColors.gold : AppColors.fog,
        ),
      ),
    );
  }
}
