import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../shared/ambient_clock.dart';

/// Haritadaki canlı okyanus: balık sürüleri, zıplayan yunuslar, kaplumbağa,
/// denizanası, kabarcıklar ve martılar. Tek bir ressamla çizilir.
class OceanLife extends StatelessWidget {
  const OceanLife({super.key, required this.islandCenters});

  /// Ada merkezleri: canlılar adaların boş tarafına yerleştirilir.
  final List<Offset> islandCenters;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: AmbientBuilder(
        builder: (context, t) => CustomPaint(
          painter: OceanLifePainter(
            t: t,
            islands: islandCenters,
            visible: _visibleRect(context),
          ),
        ),
      ),
    ),
  );

  /// Uzun harita tuvalinin ekranda görünen kısmı (yerel koordinatlarda).
  /// Görünmeyen canlılar hiç çizilmez.
  static Rect? _visibleRect(BuildContext context) {
    final box = context.findRenderObject();
    final view = View.maybeOf(context);
    if (box is! RenderBox || !box.hasSize || !box.attached || view == null) {
      return null;
    }
    final screen = view.physicalSize / view.devicePixelRatio;
    final origin = box.localToGlobal(Offset.zero);
    return Rect.fromLTWH(
      -origin.dx,
      -origin.dy,
      screen.width,
      screen.height,
    ).inflate(120);
  }
}

class OceanLifePainter extends CustomPainter {
  OceanLifePainter({required this.t, required this.islands, this.visible});

  /// Çizilecek alan; dışındaki canlılar atlanır. Boşsa her şey çizilir.
  final Rect? visible;

  bool _shows(double y) {
    final v = visible;
    return v == null || (y >= v.top && y <= v.bottom);
  }

  /// Saniye cinsinden zaman.
  final double t;
  final List<Offset> islands;

  static const _fishColors = [
    (Color(0xFFFF8A00), Color(0xFFFFFFFF)), // palyaço balığı
    (Color(0xFFFACC15), Color(0xFF1D4ED8)),
    (Color(0xFF3B82F6), Color(0xFFFDE047)),
    (Color(0xFFEC4899), Color(0xFFFFFFFF)),
    (Color(0xFF22D3EE), Color(0xFF0F766E)),
    (Color(0xFFA855F7), Color(0xFFFDE68A)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Kabarcıklar
    final bubble = Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < 26; i++) {
      final x = (i * 97.0 + math.sin(t * 0.8 + i) * 8) % w;
      final rise = (t * (14 + i % 5 * 3) + i * 131) % 260;
      final baseY = (i * 233.0) % h;
      final y = baseY - rise;
      if (y < 0 || !_shows(y)) continue;
      canvas.drawCircle(Offset(x, y), 2.5 + (i % 3), bubble);
    }

    // Balık sürüleri: her şeritte farklı yön ve renk.
    var lane = 0;
    for (var y = 120.0; y < h - 60; y += 150, lane++) {
      if (!_shows(y)) continue;
      final dir = lane.isEven ? 1.0 : -1.0;
      final speed = 22.0 + (lane % 4) * 7;
      final colors = _fishColors[lane % _fishColors.length];
      final span = w + 160;
      final head = ((t * speed + lane * 173) % span) - 80;
      final x0 = dir > 0 ? head : w - head;
      final count = 3 + lane % 3;
      for (var k = 0; k < count; k++) {
        final fx = x0 - dir * k * 22 + math.sin(t * 2 + k) * 4;
        final fy =
            y +
            (k.isEven ? -1 : 1) * (k * 6.0) +
            math.sin(t * 3 + k + lane) * 3;
        _fish(canvas, Offset(fx, fy), dir, 0.8 + (k % 2) * 0.25, colors, t + k);
      }
    }

    // Adaların boş tarafında yunus, kaplumbağa ve denizanası.
    for (var i = 0; i < islands.length; i++) {
      final c = islands[i];
      if (!_shows(c.dy)) continue;
      final freeLeft = c.dx > w / 2;
      final sideX = freeLeft ? w * 0.17 : w * 0.83;
      switch (i % 4) {
        case 0:
          _dolphinJump(
            canvas,
            Offset(sideX, c.dy + 40),
            freeLeft ? 1 : -1,
            t + i * 1.7,
          );
        case 1:
          _turtle(
            canvas,
            Offset(sideX + math.sin(t * 0.3 + i) * 30, c.dy - 10),
            t + i,
          );
        case 2:
          _jelly(
            canvas,
            Offset(sideX, c.dy + 20 + math.sin(t * 0.9 + i) * 10),
            t + i,
          );
        case 3:
          _dolphinJump(
            canvas,
            Offset(sideX, c.dy + 30),
            freeLeft ? -1 : 1,
            t + i * 2.3,
          );
          _jelly(
            canvas,
            Offset(
              sideX + (freeLeft ? 40 : -40),
              c.dy - 70 + math.sin(t + i) * 8,
            ),
            t + i + 3,
          );
      }
      // Yengeç kabukları gibi küçük deniz yıldızları sığlıkta.
      if (i.isOdd) {
        _starfish(canvas, Offset(sideX + (freeLeft ? 30 : -30), c.dy + 85), 9);
      }
    }

    // Martılar
    for (var i = 0; i < 5; i++) {
      final span = w + 120;
      final x = ((t * (30 + i * 6) + i * 211) % span) - 60;
      final y = (i * 613.0 + 90) % h + math.sin(t * 1.3 + i) * 12;
      if (!_shows(y)) continue;
      _gull(canvas, Offset(x, y), t * 6 + i);
    }
  }

  void _fish(
    Canvas canvas,
    Offset p,
    double dir,
    double scale,
    (Color, Color) colors,
    double phase,
  ) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(dir * scale, scale);
    final (body, stripe) = colors;
    final wag = math.sin(phase * 10) * 2.5;
    final tail = Path()
      ..moveTo(-8, 0)
      ..lineTo(-17, -7 + wag)
      ..lineTo(-17, 7 + wag)
      ..close();
    canvas.drawPath(tail, Paint()..color = body);
    final bodyRect = Rect.fromCenter(
      center: Offset.zero,
      width: 22,
      height: 13,
    );
    canvas.drawOval(bodyRect, Paint()..color = body);
    canvas.save();
    canvas.clipPath(Path()..addOval(bodyRect));
    final sp = Paint()..color = stripe;
    canvas.drawRect(Rect.fromLTWH(-1, -8, 3.5, 16), sp);
    canvas.drawRect(Rect.fromLTWH(-7, -8, 2.5, 16), sp);
    canvas.restore();
    // Yüzgeç
    canvas.drawPath(
      Path()
        ..moveTo(-3, -6)
        ..quadraticBezierTo(1, -11, 5, -5)
        ..close(),
      Paint()..color = Color.lerp(body, Colors.black, 0.15)!,
    );
    canvas.drawCircle(
      const Offset(6, -1.5),
      2.2,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      const Offset(6.5, -1.5),
      1.2,
      Paint()..color = const Color(0xFF111827),
    );
    canvas.restore();
  }

  /// Periyodik zıplayan yunus; suya girerken/çıkarken sıçrama.
  void _dolphinJump(Canvas canvas, Offset water, double dir, double time) {
    const period = 6.0;
    const jump = 1.8;
    final local = time % period;
    final ripple = Paint()
      ..color = const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    if (local > jump) {
      // Su altında: hafif gölge ve dalga halkası.
      final r = 10 + (local - jump) * 3;
      canvas.drawOval(
        Rect.fromCenter(center: water, width: r * 2.6, height: r * 0.9),
        ripple
          ..color = Color.fromRGBO(
            255,
            255,
            255,
            (0.4 - (local - jump) * 0.08).clamp(0.0, 0.4),
          ),
      );
      return;
    }
    final u = local / jump;
    final dx = (u - 0.5) * 110 * dir;
    final dy = -math.sin(u * math.pi) * 80;
    final p = water + Offset(dx, dy);
    // Teğet açısı
    final vx = 110 * dir;
    final vy = -math.cos(u * math.pi) * math.pi * 80;
    final angle = math.atan2(vy, vx);

    for (final s in [0.0, 1.0]) {
      final near = (u - s).abs();
      if (near < 0.2) {
        final base = water + Offset((s - 0.5) * 110 * dir, 0);
        final a = (1 - near / 0.2);
        final splash = Paint()..color = Color.fromRGBO(255, 255, 255, 0.85 * a);
        for (var k = 0; k < 5; k++) {
          final ang = math.pi + k / 4 * math.pi;
          canvas.drawCircle(
            base + Offset(math.cos(ang) * 14, math.sin(ang) * 10 * a),
            3.5 * a + 1,
            splash,
          );
        }
        canvas.drawOval(
          Rect.fromCenter(center: base, width: 44, height: 12),
          ripple..color = Color.fromRGBO(255, 255, 255, 0.6 * a),
        );
      }
    }

    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(angle);
    if (dir < 0) canvas.scale(1, -1);
    const l = 64.0;
    final body = Path()
      ..moveTo(l * 0.5, 0) // burun
      ..quadraticBezierTo(l * 0.42, -l * 0.08, l * 0.32, -l * 0.1)
      ..quadraticBezierTo(0, -l * 0.2, -l * 0.38, -l * 0.04)
      ..lineTo(-l * 0.5, -l * 0.13) // kuyruk üst
      ..lineTo(-l * 0.46, 0)
      ..lineTo(-l * 0.5, l * 0.13) // kuyruk alt
      ..lineTo(-l * 0.38, l * 0.04)
      ..quadraticBezierTo(0, l * 0.14, l * 0.32, l * 0.06)
      ..quadraticBezierTo(l * 0.44, l * 0.05, l * 0.5, 0)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF60A5FA), Color(0xFF1E40AF)],
        ).createShader(Rect.fromLTWH(-l / 2, -l * 0.2, l, l * 0.34)),
    );
    // Karın
    canvas.drawPath(
      Path()
        ..moveTo(l * 0.4, l * 0.04)
        ..quadraticBezierTo(0, l * 0.14, -l * 0.3, l * 0.04)
        ..quadraticBezierTo(0, l * 0.08, l * 0.4, l * 0.04),
      Paint()..color = const Color(0xFFDBEAFE),
    );
    // Sırt yüzgeci
    canvas.drawPath(
      Path()
        ..moveTo(-l * 0.02, -l * 0.15)
        ..quadraticBezierTo(-l * 0.1, -l * 0.3, -l * 0.16, -l * 0.28)
        ..quadraticBezierTo(-l * 0.12, -l * 0.18, -l * 0.14, -l * 0.12)
        ..close(),
      Paint()..color = const Color(0xFF1E3A8A),
    );
    // Göz ve gülümseme
    canvas.drawCircle(
      Offset(l * 0.3, -l * 0.04),
      2.6,
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawCircle(
      Offset(l * 0.31, -l * 0.05),
      0.9,
      Paint()..color = Colors.white,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(l * 0.4, l * 0.0), width: 10, height: 6),
      0.2,
      1.6,
      false,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.restore();
  }

  void _turtle(Canvas canvas, Offset p, double time) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(math.sin(time * 0.3) * 0.25);
    final flip = math.sin(time * 2.2) * 0.4;
    final skin = Paint()..color = const Color(0xFF86EFAC);
    for (final s in [-1.0, 1.0]) {
      // Yüzgeçler
      canvas.save();
      canvas.translate(8, s * 12);
      canvas.rotate(s * (0.6 + flip));
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(4, 0), width: 16, height: 7),
        skin,
      );
      canvas.restore();
      canvas.save();
      canvas.translate(-10, s * 10);
      canvas.rotate(s * (2.4 - flip));
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(3, 0), width: 10, height: 6),
        skin,
      );
      canvas.restore();
    }
    canvas.drawCircle(const Offset(19, 0), 6, skin);
    canvas.drawCircle(
      const Offset(21, -2),
      1.3,
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 30, height: 26),
      Paint()..color = const Color(0xFF15803D),
    );
    final plate = Paint()..color = const Color(0xFF65A30D);
    canvas.drawCircle(Offset.zero, 5, plate);
    for (var k = 0; k < 6; k++) {
      final a = k / 6 * math.pi * 2;
      canvas.drawCircle(Offset(math.cos(a) * 9, math.sin(a) * 8), 3.2, plate);
    }
    canvas.restore();
  }

  void _jelly(Canvas canvas, Offset p, double time) {
    final pulse = 1 + math.sin(time * 2.5) * 0.08;
    final dome = Rect.fromCenter(
      center: p,
      width: 26 * pulse,
      height: 22 / pulse,
    );
    final tentacle = Paint()
      ..color = const Color(0xAAF9A8D4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var k = -2; k <= 2; k++) {
      final path = Path()..moveTo(p.dx + k * 4.5, p.dy + 2);
      for (var s = 1; s <= 4; s++) {
        path.lineTo(
          p.dx + k * 4.5 + math.sin(time * 3 + s + k) * 3,
          p.dy + 2 + s * 6,
        );
      }
      canvas.drawPath(path, tentacle);
    }
    canvas.drawArc(
      dome,
      math.pi,
      math.pi,
      true,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xEEFBCFE8), Color(0xCCEC4899)],
        ).createShader(dome),
    );
    canvas.drawCircle(
      p.translate(-4, -4),
      1.6,
      Paint()..color = const Color(0xFF831843),
    );
    canvas.drawCircle(
      p.translate(4, -4),
      1.6,
      Paint()..color = const Color(0xFF831843),
    );
  }

  void _starfish(Canvas canvas, Offset p, double r) {
    final path = Path();
    for (var k = 0; k < 10; k++) {
      final a = -math.pi / 2 + k * math.pi / 5;
      final rr = k.isEven ? r : r * 0.45;
      final pt = p + Offset(math.cos(a) * rr, math.sin(a) * rr);
      k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFB923C));
    canvas.drawCircle(p, 1.4, Paint()..color = const Color(0xFFFED7AA));
  }

  void _gull(Canvas canvas, Offset p, double flap) {
    final f = math.sin(flap) * 4;
    final path = Path()
      ..moveTo(p.dx - 12, p.dy - f)
      ..quadraticBezierTo(p.dx - 6, p.dy - 7 - f, p.dx, p.dy)
      ..quadraticBezierTo(p.dx + 6, p.dy - 7 - f, p.dx + 12, p.dy - f);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(OceanLifePainter old) => old.t != t;
}
