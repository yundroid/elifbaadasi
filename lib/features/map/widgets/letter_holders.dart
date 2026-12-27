import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../shared/ambient_clock.dart';
import '../../../shared/widgets/arabic_text.dart';

/// Haritada harfi taşıyan şey: çiçek, kaplumbağa, deniz kabuğu, rüzgâr gülü,
/// altın, bayrak, ayçiçeği, sincap, balon, kitap.
enum HolderStyle {
  flower,
  turtle,
  shell,
  pinwheel,
  coin,
  flag,
  sunflower,
  squirrel,
  balloon,
  book,
  butterfly,
}

/// Bir harfi (ya da heceyi) temalı bir taşıyıcının üstünde gösterir.
class LetterHolder extends StatelessWidget {
  const LetterHolder({
    super.key,
    required this.text,
    required this.style,
    required this.color,
    this.size = 46,
  });

  final String text;
  final HolderStyle style;
  final Color color;
  final double size;

  /// Taşıyıcı içinde yazının merkezi (0..1).
  Offset get _textCenter => switch (style) {
    HolderStyle.turtle => const Offset(0.46, 0.45),
    HolderStyle.flag => const Offset(0.6, 0.3),
    HolderStyle.squirrel => const Offset(0.36, 0.5),
    HolderStyle.balloon => const Offset(0.5, 0.36),
    HolderStyle.pinwheel => const Offset(0.5, 0.36),
    HolderStyle.sunflower => const Offset(0.5, 0.36),
    HolderStyle.flower => const Offset(0.5, 0.42),
    HolderStyle.book => const Offset(0.5, 0.48),
    HolderStyle.butterfly => const Offset(0.5, 0.5),
    _ => const Offset(0.5, 0.5),
  };

  Size get _box => switch (style) {
    HolderStyle.turtle => Size(size * 1.3, size),
    HolderStyle.squirrel => Size(size * 1.2, size * 1.1),
    HolderStyle.flag => Size(size * 1.05, size * 1.25),
    HolderStyle.balloon ||
    HolderStyle.pinwheel ||
    HolderStyle.sunflower => Size(size, size * 1.4),
    HolderStyle.book => Size(size * 1.3, size * 0.95),
    HolderStyle.butterfly => Size(size * 1.5, size * 1.05),
    _ => Size(size, size),
  };

  @override
  Widget build(BuildContext context) {
    final box = _box;
    final animated =
        style == HolderStyle.pinwheel ||
        style == HolderStyle.balloon ||
        style == HolderStyle.butterfly;
    Widget paint(double t) =>
        CustomPaint(size: box, painter: _HolderPainter(style, color, t));
    final label = ArabicText(
      text,
      fontSize: size * 0.44,
      height: 1.5,
      fontWeight: FontWeight.w700,
      color: style == HolderStyle.coin
          ? const Color(0xFF78350F)
          : const Color(0xFF1F2937),
    );
    final c = _textCenter;
    final body = SizedBox(
      width: box.width,
      height: box.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: animated
                ? AmbientBuilder(builder: (_, t) => paint(t))
                : paint(0),
          ),
          Positioned(
            left: box.width * c.dx - size * 0.4,
            top: box.height * c.dy - size * 0.4,
            width: size * 0.8,
            height: size * 0.8,
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: label),
            ),
          ),
        ],
      ),
    );
    if (style != HolderStyle.balloon) return body;
    // Balonlar hafifçe süzülür.
    return AmbientBuilder(
      builder: (_, t) => Transform.translate(
        offset: Offset(0, math.sin(t * 1.6 + text.length) * 3),
        child: body,
      ),
    );
  }
}

class _HolderPainter extends CustomPainter {
  _HolderPainter(this.style, this.color, this.t);
  final HolderStyle style;
  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    switch (style) {
      case HolderStyle.butterfly:
        // Kanat çırpma: kanatlar yatayda hafifçe daralıp genişler.
        final flap = 0.75 + 0.25 * math.cos(t * 7 + color.toARGB32() % 7);
        final c = Offset(w / 2, h / 2);
        final wing = Paint()..color = color;
        final wingLight = Paint()
          ..color = Color.lerp(color, Colors.white, 0.45)!;
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.scale(side * flap, 1);
          canvas.drawOval(
            Rect.fromLTWH(w * 0.08, -h * 0.5, w * 0.42, h * 0.62),
            wing,
          );
          canvas.drawOval(
            Rect.fromLTWH(w * 0.1, h * 0.02, w * 0.3, h * 0.44),
            wingLight,
          );
          canvas.restore();
        }
        // Gövde, antenler ve yazı için yuvarlak alan
        final body = Paint()..color = const Color(0xFF3F2A1D);
        canvas.drawLine(
          c.translate(-3, -h * 0.34),
          c.translate(-9, -h * 0.5),
          body..strokeWidth = 1.6,
        );
        canvas.drawLine(
          c.translate(3, -h * 0.34),
          c.translate(9, -h * 0.5),
          body,
        );
        canvas.drawCircle(c, h * 0.36, Paint()..color = Colors.white);
        canvas.drawCircle(
          c,
          h * 0.36,
          Paint()
            ..color = const Color(0xFF3F2A1D)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      case HolderStyle.flower:
        _petals(canvas, Offset(w / 2, h * 0.42), w * 0.48, color, 6);
        canvas.drawCircle(
          Offset(w / 2, h * 0.42),
          w * 0.3,
          Paint()..color = const Color(0xFFFFFBEB),
        );
      case HolderStyle.sunflower:
        final c = Offset(w / 2, w / 2);
        _stem(canvas, c, h);
        _petals(canvas, c, w * 0.5, const Color(0xFFFACC15), 12);
        canvas.drawCircle(
          c,
          w * 0.32,
          Paint()..color = const Color(0xFFFEF3C7),
        );
        canvas.drawCircle(
          c,
          w * 0.32,
          Paint()
            ..color = const Color(0xFF92400E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      case HolderStyle.pinwheel:
        final c = Offset(w / 2, w / 2);
        canvas.drawLine(
          c,
          Offset(w / 2, h),
          Paint()
            ..color = const Color(0xFF92400E)
            ..strokeWidth = 3,
        );
        const cols = [
          Color(0xFFEF4444),
          Color(0xFF3B82F6),
          Color(0xFFFACC15),
          Color(0xFF10B981),
        ];
        for (var k = 0; k < 4; k++) {
          final a = t * 3 + k * math.pi / 2;
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(a);
          final blade = Path()
            ..moveTo(0, 0)
            ..lineTo(w * 0.5, -w * 0.08)
            ..quadraticBezierTo(w * 0.5, w * 0.24, 0, 0)
            ..close();
          canvas.drawPath(blade, Paint()..color = cols[k]);
          canvas.restore();
        }
        canvas.drawCircle(c, w * 0.27, Paint()..color = Colors.white);
        canvas.drawCircle(
          c,
          w * 0.27,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      case HolderStyle.turtle:
        final skin = Paint()..color = const Color(0xFF86EFAC);
        final cx = w * 0.46;
        final cy = h * 0.5;
        canvas.drawCircle(Offset(w * 0.9, cy - 2), h * 0.16, skin);
        canvas.drawCircle(
          Offset(w * 0.93, cy - 4),
          1.8,
          Paint()..color = Colors.black,
        );
        for (final o in [
          Offset(cx - w * 0.28, cy + h * 0.32),
          Offset(cx + w * 0.26, cy + h * 0.32),
          Offset(cx - w * 0.28, cy - h * 0.3),
          Offset(cx + w * 0.26, cy - h * 0.3),
        ]) {
          canvas.drawOval(
            Rect.fromCenter(center: o, width: w * 0.2, height: h * 0.18),
            skin,
          );
        }
        final shell = Rect.fromCenter(
          center: Offset(cx, cy),
          width: w * 0.78,
          height: h * 0.86,
        );
        canvas.drawOval(shell, Paint()..color = const Color(0xFF15803D));
        canvas.drawOval(
          shell.deflate(4),
          Paint()..color = const Color(0xFFBBF7D0),
        );
      case HolderStyle.shell:
        final c = Offset(w / 2, h * 0.58);
        final r = Rect.fromCenter(center: c, width: w, height: h * 0.95);
        final path = Path()
          ..moveTo(r.left, c.dy + h * 0.1)
          ..quadraticBezierTo(r.left, r.top, c.dx, r.top)
          ..quadraticBezierTo(r.right, r.top, r.right, c.dy + h * 0.1)
          ..quadraticBezierTo(c.dx, r.bottom + h * 0.08, r.left, c.dy + h * 0.1)
          ..close();
        canvas.drawPath(path, Paint()..color = const Color(0xFFFBCFE8));
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFFEC4899)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
        final line = Paint()
          ..color = const Color(0x55EC4899)
          ..strokeWidth = 1.5;
        for (var k = -2; k <= 2; k++) {
          canvas.drawLine(
            Offset(c.dx, r.bottom - 2),
            Offset(c.dx + k * w * 0.18, r.top + 6),
            line,
          );
        }
      case HolderStyle.coin:
        final c = Offset(w / 2, h / 2);
        canvas.drawCircle(
          c.translate(0, 3),
          w * 0.48,
          Paint()..color = const Color(0xFFB45309),
        );
        canvas.drawCircle(
          c,
          w * 0.48,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.4),
              colors: [Color(0xFFFEF08A), Color(0xFFF59E0B)],
            ).createShader(Rect.fromCircle(center: c, radius: w * 0.48)),
        );
        canvas.drawCircle(
          c,
          w * 0.38,
          Paint()
            ..color = const Color(0xFFD97706)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      case HolderStyle.flag:
        canvas.drawLine(
          Offset(w * 0.12, 0),
          Offset(w * 0.12, h),
          Paint()
            ..color = const Color(0xFF78350F)
            ..strokeWidth = 3,
        );
        final flag = Path()
          ..moveTo(w * 0.14, h * 0.02)
          ..lineTo(w, h * 0.08)
          ..quadraticBezierTo(w * 0.9, h * 0.3, w, h * 0.54)
          ..lineTo(w * 0.14, h * 0.58)
          ..close();
        canvas.drawPath(flag, Paint()..color = Colors.white);
        canvas.drawPath(
          flag,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      case HolderStyle.squirrel:
        // Kuyruk
        final tail = Path()
          ..moveTo(w * 0.78, h * 0.9)
          ..quadraticBezierTo(w * 1.08, h * 0.6, w * 0.9, h * 0.2)
          ..quadraticBezierTo(w * 0.78, h * 0.05, w * 0.7, h * 0.3)
          ..quadraticBezierTo(w * 0.86, h * 0.55, w * 0.68, h * 0.85)
          ..close();
        canvas.drawPath(tail, Paint()..color = const Color(0xFFC2410C));
        final fur = Paint()..color = const Color(0xFFEA580C);
        canvas.drawOval(
          Rect.fromLTWH(w * 0.5, h * 0.45, w * 0.3, h * 0.48),
          fur,
        );
        canvas.drawCircle(Offset(w * 0.68, h * 0.34), w * 0.14, fur);
        canvas.drawCircle(Offset(w * 0.73, h * 0.18), w * 0.05, fur);
        canvas.drawCircle(
          Offset(w * 0.64, h * 0.31),
          1.8,
          Paint()..color = Colors.black,
        );
        // Tabela
        final sign = RRect.fromRectAndRadius(
          Rect.fromLTWH(0, h * 0.16, w * 0.66, h * 0.68),
          const Radius.circular(8),
        );
        canvas.drawRRect(sign, Paint()..color = const Color(0xFFFEF3C7));
        canvas.drawRRect(
          sign,
          Paint()
            ..color = const Color(0xFF92400E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
        // Pati
        canvas.drawCircle(Offset(w * 0.6, h * 0.58), w * 0.06, fur);
      case HolderStyle.balloon:
        final c = Offset(w / 2, w * 0.5);
        canvas.drawLine(
          c.translate(0, w * 0.5),
          Offset(w / 2, h),
          Paint()
            ..color = const Color(0xAAFFFFFF)
            ..strokeWidth = 1.5,
        );
        final r = Rect.fromCenter(center: c, width: w, height: w * 1.08);
        canvas.drawOval(
          r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.4, -0.4),
              colors: [Color.lerp(color, Colors.white, 0.7)!, color],
            ).createShader(r),
        );
      case HolderStyle.book:
        final page = Paint()..color = Colors.white;
        final cover = Paint()..color = color;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, h * 0.08, w, h * 0.92),
            const Radius.circular(6),
          ),
          cover,
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.06, h * 0.02, w * 0.43, h * 0.84),
          page,
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.51, h * 0.02, w * 0.43, h * 0.84),
          page,
        );
        canvas.drawLine(
          Offset(w / 2, h * 0.02),
          Offset(w / 2, h * 0.86),
          Paint()
            ..color = const Color(0x33000000)
            ..strokeWidth = 1.5,
        );
    }
  }

  void _petals(Canvas canvas, Offset c, double r, Color col, int n) {
    final p = Paint()..color = col;
    for (var k = 0; k < n; k++) {
      final a = k / n * math.pi * 2;
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(math.cos(a) * r * 0.62, math.sin(a) * r * 0.62),
          width: r * (n > 8 ? 0.45 : 0.7),
          height: r * (n > 8 ? 0.45 : 0.7),
        ),
        p,
      );
    }
  }

  void _stem(Canvas canvas, Offset c, double h) {
    final stem = Paint()
      ..color = const Color(0xFF16A34A)
      ..strokeWidth = 3;
    canvas.drawLine(c, Offset(c.dx, h), stem);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(c.dx + 6, h * 0.82), width: 12, height: 6),
      Paint()..color = const Color(0xFF22C55E),
    );
  }

  @override
  bool shouldRepaint(_HolderPainter old) =>
      old.t != t || old.style != style || old.color != color;
}
