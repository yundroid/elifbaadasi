import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/island_model.dart';
import '../../../shared/widgets/confetti_overlay.dart';

/// Haritadaki 2.5D ada. Kilitliyse sisli/soluk, tamamlandıysa renkli ve
/// yıldızlı, şu anki adaysa nabız gibi parlar.
class IslandTile extends StatefulWidget {
  const IslandTile({
    super.key,
    required this.island,
    required this.unlocked,
    required this.completed,
    required this.isCurrent,
    required this.stars,
    required this.onTap,
  });

  final IslandModel island;
  final bool unlocked;
  final bool completed;
  final bool isCurrent;
  final int stars;
  final VoidCallback onTap;

  @override
  State<IslandTile> createState() => _IslandTileState();
}

class _IslandTileState extends State<IslandTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locked = !widget.unlocked;
    return Semantics(
      button: true,
      label:
          '${widget.island.number}. ada: ${widget.island.title}${locked ? ', kilitli' : ''}',
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final glow = widget.isCurrent && !locked ? _pulse.value : 0.0;
            return Transform.translate(
              offset: Offset(0, -glow * 6),
              child: child,
            );
          },
          child: Column(
            children: [
              SizedBox(
                height: 28,
                child: widget.completed || widget.stars > 0
                    ? StarRow(stars: widget.stars, size: 24)
                    : null,
              ),
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _pulse,
                        builder: (_, _) => CustomPaint(
                          painter: IslandPainter(
                            color: widget.island.color,
                            locked: locked,
                            glow: widget.isCurrent && !locked
                                ? _pulse.value
                                : 0,
                            lighthouse:
                                widget.island.section == IslandSection.surahs,
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: const Alignment(0, -0.35),
                      child: Opacity(
                        opacity: locked ? 0.35 : 1,
                        child: Text(
                          widget.island.emoji,
                          style: const TextStyle(fontSize: 40),
                        ),
                      ),
                    ),
                    if (locked)
                      const Align(
                        alignment: Alignment(0, -0.1),
                        child: Icon(
                          Icons.lock_rounded,
                          color: Color(0xFF475569),
                          size: 34,
                        ),
                      ),
                    if (widget.completed)
                      const Align(
                        alignment: Alignment(0.75, -0.6),
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.success,
                          child: Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              _Sign(
                text: '${widget.island.number}. ${widget.island.title}',
                dimmed: locked,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sign extends StatelessWidget {
  const _Sign({required this.text, required this.dimmed});
  final String text;
  final bool dimmed;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: dimmed ? const Color(0xFF94A3B8) : AppColors.woodLight,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: dimmed ? const Color(0xFF64748B) : AppColors.wood,
        width: 2,
      ),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: AppColors.sand,
        fontWeight: FontWeight.w900,
        fontSize: 12,
      ),
    ),
  );
}

/// 2.5D ada çizimi: su halkası, kum tabanı (yan yüzlü), çimenli tepe.
class IslandPainter extends CustomPainter {
  IslandPainter({
    required this.color,
    required this.locked,
    this.glow = 0,
    this.lighthouse = false,
  });

  final Color color;
  final bool locked;
  final double glow;
  final bool lighthouse;

  Color _c(Color c) {
    if (!locked) return c;
    // Sisli: gri tonlama + açıklık.
    final g = (0.3 * c.r + 0.59 * c.g + 0.11 * c.b);
    return Color.from(
      alpha: 1,
      red: g,
      green: g,
      blue: g,
    ).withValues(alpha: 0.75);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h * 0.62);

    if (glow > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: center, width: w * 1.05, height: h * 0.62),
        Paint()
          ..color = AppColors.goldLight.withValues(alpha: 0.25 + glow * 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }

    // Su halkası
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, h * 0.05),
        width: w * 0.98,
        height: h * 0.42,
      ),
      Paint()..color = const Color(0x55FFFFFF),
    );

    // Kumun yan yüzü (derinlik)
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, h * 0.03),
        width: w * 0.86,
        height: h * 0.34,
      ),
      Paint()..color = _c(const Color(0xFFD9A55B)),
    );
    // Kum üst yüzü
    canvas.drawOval(
      Rect.fromCenter(center: center, width: w * 0.86, height: h * 0.3),
      Paint()..color = _c(AppColors.sandDark),
    );

    // Çimenli tepe
    final hill = Path()
      ..moveTo(center.dx - w * 0.34, center.dy - h * 0.01)
      ..quadraticBezierTo(
        center.dx - w * 0.3,
        center.dy - h * 0.32,
        center.dx,
        center.dy - h * 0.34,
      )
      ..quadraticBezierTo(
        center.dx + w * 0.3,
        center.dy - h * 0.32,
        center.dx + w * 0.34,
        center.dy - h * 0.01,
      )
      ..quadraticBezierTo(
        center.dx,
        center.dy + h * 0.07,
        center.dx - w * 0.34,
        center.dy - h * 0.01,
      )
      ..close();
    canvas.drawPath(
      hill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _c(Color.lerp(color, Colors.white, 0.25)!),
            _c(Color.lerp(color, Colors.black, 0.15)!),
          ],
        ).createShader(Rect.fromLTWH(0, center.dy - h * 0.34, w, h * 0.4)),
    );

    if (lighthouse && !locked) {
      _drawLighthouse(canvas, center.translate(w * 0.22, -h * 0.18), w);
    }

    if (locked) {
      // Sis bulutları
      final fog = Paint()..color = const Color(0xCCF1F5F9);
      for (final o in const [
        Offset(-0.25, -0.15),
        Offset(0.0, -0.22),
        Offset(0.25, -0.12),
        Offset(-0.1, 0.02),
        Offset(0.18, 0.04),
      ]) {
        canvas.drawCircle(center.translate(o.dx * w, o.dy * h), w * 0.14, fog);
      }
    }
  }

  void _drawLighthouse(Canvas canvas, Offset base, double w) {
    final body = Path()
      ..moveTo(base.dx - w * 0.05, base.dy)
      ..lineTo(base.dx - w * 0.03, base.dy - w * 0.28)
      ..lineTo(base.dx + w * 0.03, base.dy - w * 0.28)
      ..lineTo(base.dx + w * 0.05, base.dy)
      ..close();
    canvas.drawPath(body, Paint()..color = Colors.white);
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          base.dx - w * 0.045,
          base.dy - w * (0.06 + i * 0.09),
          w * 0.09,
          w * 0.03,
        ),
        Paint()..color = AppColors.error,
      );
    }
    final lamp = base.translate(0, -w * 0.31);
    canvas.drawCircle(lamp, w * 0.035, Paint()..color = AppColors.goldLight);
    final beam = Path()
      ..moveTo(lamp.dx, lamp.dy)
      ..lineTo(lamp.dx - w * 0.3, lamp.dy - w * 0.08 - glow * w * 0.04)
      ..lineTo(lamp.dx - w * 0.3, lamp.dy + w * 0.04)
      ..close();
    canvas.drawPath(
      beam,
      Paint()..color = AppColors.goldLight.withValues(alpha: 0.35),
    );
    canvas.drawArc(
      Rect.fromCircle(center: lamp.translate(0, -w * 0.03), radius: w * 0.04),
      math.pi,
      math.pi,
      true,
      Paint()..color = AppColors.wood,
    );
  }

  @override
  bool shouldRepaint(IslandPainter old) =>
      old.glow != glow || old.locked != locked || old.color != color;
}
