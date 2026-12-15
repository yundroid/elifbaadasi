import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Tüm macera ekranlarının ortak iskeleti: okyanus arka planı, ahşap geri
/// butonu, başlık ve isteğe bağlı alt bölüm (genelde Bilge Baykuş).
class AdventureScaffold extends StatelessWidget {
  const AdventureScaffold({
    super.key,
    required this.title,
    required this.body,
    this.bottom,
    this.trailing,
    this.onBack,
    this.background = OceanBackgroundStyle.ocean,
  });

  final String title;
  final Widget body;
  final Widget? bottom;
  final Widget? trailing;
  final VoidCallback? onBack;
  final OceanBackgroundStyle background;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanBackground(
        style: background,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: [
                    RoundWoodIcon(
                      icon: Icons.arrow_back_rounded,
                      semanticLabel: 'Geri',
                      onTap:
                          onBack ??
                          () => context.canPop()
                              ? context.pop()
                              : context.go('/'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).appBarTheme.titleTextStyle
                            ?.copyWith(
                              color: background == OceanBackgroundStyle.sand
                                  ? AppColors.wood
                                  : AppColors.white,
                              shadows: background == OceanBackgroundStyle.sand
                                  ? const []
                                  : const [
                                      Shadow(
                                        color: Color(0x66000000),
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                            ),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
              Expanded(child: body),
              if (bottom != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: bottom!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yuvarlak ahşap ikon butonu.
class RoundWoodIcon extends StatelessWidget {
  const RoundWoodIcon({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 48,
    this.semanticLabel,
    this.color = AppColors.woodLight,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? semanticLabel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: AppColors.wood, width: 3),
            boxShadow: const [
              BoxShadow(color: AppColors.wood, offset: Offset(0, 4)),
            ],
          ),
          child: Icon(icon, color: AppColors.sand, size: size * 0.55),
        ),
      ),
    );
  }
}

enum OceanBackgroundStyle { ocean, sand, night }

/// Hafif dalgalanan okyanus arka planı.
class OceanBackground extends StatefulWidget {
  const OceanBackground({
    super.key,
    required this.child,
    this.style = OceanBackgroundStyle.ocean,
    this.animate = true,
  });

  final Widget child;
  final OceanBackgroundStyle style;
  final bool animate;

  @override
  State<OceanBackground> createState() => _OceanBackgroundState();
}

class _OceanBackgroundState extends State<OceanBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = switch (widget.style) {
      OceanBackgroundStyle.ocean => const [
        AppColors.ocean,
        AppColors.oceanDeep,
      ],
      OceanBackgroundStyle.sand => const [AppColors.sand, AppColors.sandDark],
      OceanBackgroundStyle.night => const [
        Color(0xFF1E3A8A),
        Color(0xFF0F172A),
      ],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          if (widget.style != OceanBackgroundStyle.sand)
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, _) =>
                      CustomPaint(painter: WavesPainter(phase: _c.value)),
                ),
              ),
            ),
          Positioned.fill(child: widget.child),
        ],
      ),
    );
  }
}

/// Yatay dalga çizgileri.
class WavesPainter extends CustomPainter {
  WavesPainter({required this.phase, this.spacing = 90});
  final double phase;
  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x22FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    var row = 0;
    for (var y = spacing / 2; y < size.height; y += spacing) {
      final shift = (row.isEven ? 1 : -1) * phase * 2 * math.pi;
      for (var x = -40.0 + (row.isEven ? 0 : 60); x < size.width; x += 130) {
        final path = Path();
        for (var i = 0; i <= 12; i++) {
          final px = x + i * 4.0;
          final py = y + math.sin(i / 12 * 2 * math.pi + shift) * 4;
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        canvas.drawPath(path, paint);
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(WavesPainter old) => old.phase != phase;
}
