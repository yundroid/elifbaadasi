import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Harekeli Arapça metin: her zaman RTL ve harekeler kırpılmasın diye geniş
/// satır yüksekliği ile çizilir.
class ArabicText extends StatelessWidget {
  const ArabicText(
    this.text, {
    super.key,
    this.fontSize = 48,
    this.color = AppColors.ink,
    this.fontWeight = FontWeight.w400,
    this.height = 2.0,
    this.textAlign = TextAlign.center,
    this.shadows,
    this.maxLines,
  });

  final String text;
  final double fontSize;
  final Color color;
  final FontWeight fontWeight;
  final double height;
  final TextAlign textAlign;
  final List<Shadow>? shadows;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Text(
        text,
        textAlign: textAlign,
        maxLines: maxLines,
        // Harekeler kırpılmasın: üst/alt boşluğu da yazı tipine bırak.
        textHeightBehavior: const TextHeightBehavior(
          applyHeightToFirstAscent: true,
          applyHeightToLastDescent: true,
        ),
        style: AppTheme.arabic(
          fontSize: fontSize,
          color: color,
          fontWeight: fontWeight,
          height: height,
          shadows: shadows,
        ),
      ),
    );
  }
}
