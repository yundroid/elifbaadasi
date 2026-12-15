import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Asset gerektirmeyen konfeti + yıldız parıltısı patlaması.
class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({
    super.key,
    this.particleCount = 70,
    this.duration = const Duration(milliseconds: 2600),
    this.loop = false,
  });

  final int particleCount;
  final Duration duration;
  final bool loop;

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    const colors = [
      AppColors.gold,
      AppColors.goldLight,
      AppColors.success,
      AppColors.ocean,
      Color(0xFFF472B6),
      Color(0xFFA78BFA),
    ];
    _particles = List.generate(widget.particleCount, (i) {
      final angle = -math.pi / 2 + (rnd.nextDouble() - 0.5) * math.pi * 1.1;
      final speed = 0.6 + rnd.nextDouble() * 0.9;
      return _Particle(
        vx: math.cos(angle) * speed * 0.6,
        vy: math.sin(angle) * speed,
        color: colors[i % colors.length],
        size: 6 + rnd.nextDouble() * 8,
        spin: (rnd.nextDouble() - 0.5) * 12,
        star: i % 5 == 0,
      );
    });
    if (widget.loop) {
      _c.repeat();
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_particles, _c.value),
        ),
      ),
    );
  }
}

class _Particle {
  _Particle({
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
    required this.spin,
    required this.star,
  });
  final double vx, vy, size, spin;
  final Color color;
  final bool star;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.particles, this.t);
  final List<_Particle> particles;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.45);
    const gravity = 1.6;
    for (final p in particles) {
      final x = origin.dx + p.vx * t * size.width;
      final y =
          origin.dy + (p.vy * t + 0.5 * gravity * t * t) * size.height * 0.6;
      final opacity = (1 - t).clamp(0.0, 1.0);
      final paint = Paint()..color = p.color.withValues(alpha: opacity);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * t);
      if (p.star) {
        canvas.drawPath(starPath(Offset.zero, p.size, p.size * 0.45), paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.55,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// 5 köşeli yıldız yolu.
Path starPath(Offset center, double outer, double inner) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final r = i.isEven ? outer : inner;
    final a = -math.pi / 2 + i * math.pi / 5;
    final p = center + Offset(math.cos(a) * r, math.sin(a) * r);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

/// Tek bir parlak yıldız simgesi.
class StarIcon extends StatelessWidget {
  const StarIcon({super.key, this.filled = true, this.size = 28});
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _StarPainter(filled));
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.filled);
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final path = starPath(c, size.width / 2, size.width / 4.4);
    if (filled) {
      canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.goldLight, AppColors.gold],
          ).createShader(Offset.zero & size),
      );
    } else {
      canvas.drawPath(path, Paint()..color = const Color(0x55FFFFFF));
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.07
        ..strokeJoin = StrokeJoin.round
        ..color = filled ? const Color(0xFFB45309) : const Color(0x88475569),
    );
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.filled != filled;
}

/// 0..3 yıldız sırası.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 22, this.max = 3});
  final int stars;
  final double size;
  final int max;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < max; i++)
        Padding(
          padding: EdgeInsets.symmetric(horizontal: size * 0.06),
          child: StarIcon(filled: i < stars, size: size),
        ),
    ],
  );
}
