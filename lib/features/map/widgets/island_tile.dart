import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/game_pools.dart';
import '../../../models/island_model.dart';
import '../../../shared/widgets/arabic_text.dart';
import '../../../shared/widgets/confetti_overlay.dart';

/// Haritadaki ada: lagün, kumsal, çimen, palmiyeler, çiçekler ve hayvanlar.
/// Üstünde o adada öğretilen harflerin/harekelerin taşları durur.
/// Kilitliyse gri ve sisli, şu anki adaysa hafifçe zıplar ve parlar.
class IslandTile extends StatefulWidget {
  const IslandTile({
    super.key,
    required this.island,
    required this.unlocked,
    required this.completed,
    required this.isCurrent,
    required this.stars,
    required this.onTap,
    this.animate = true,
  });

  final IslandModel island;
  final bool unlocked;
  final bool completed;
  final bool isCurrent;
  final int stars;
  final VoidCallback onTap;
  final bool animate;

  @override
  State<IslandTile> createState() => _IslandTileState();
}

class _IslandTileState extends State<IslandTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _anim.repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  static const _greyscale = ColorFilter.matrix([
    0.33, 0.59, 0.11, 0, 20, //
    0.33, 0.59, 0.11, 0, 20, //
    0.33, 0.59, 0.11, 0, 20, //
    0, 0, 0, 0.8, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final locked = !widget.unlocked;
    final badges = GamePools.badges(widget.island);
    final island = AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final phase = _anim.value;
        final glow = widget.isCurrent && !locked
            ? (math.sin(phase * math.pi * 6) + 1) / 2
            : 0.0;
        return Transform.translate(
          offset: Offset(0, -glow * 5),
          child: CustomPaint(
            painter: IslandPainter(
              island: widget.island,
              phase: phase,
              glow: glow,
            ),
          ),
        );
      },
    );

    Widget content = Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(child: island),
        if (badges.isNotEmpty)
          Align(
            alignment: const Alignment(0, 0.12),
            child: FractionallySizedBox(
              widthFactor: 0.7,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _LetterStones(texts: badges),
              ),
            ),
          ),
      ],
    );
    if (locked) {
      content = Stack(
        alignment: Alignment.center,
        children: [
          ColorFiltered(colorFilter: _greyscale, child: content),
          const Positioned.fill(child: CustomPaint(painter: FogPainter())),
          const Align(
            alignment: Alignment(0, 0.05),
            child: Icon(Icons.lock_rounded, color: Color(0xFF475569), size: 36),
          ),
        ],
      );
    }

    return Semantics(
      button: true,
      label:
          '${widget.island.number}. ada: ${widget.island.title}${locked ? ', kilitli' : ''}',
      child: GestureDetector(
        onTap: widget.onTap,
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
                children: [
                  Positioned.fill(child: content),
                  if (widget.completed)
                    const Align(
                      alignment: Alignment(0.85, -0.75),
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
    );
  }
}

/// Adanın üstünde hafif kavisli dizilmiş harf taşları (sağdan sola).
class _LetterStones extends StatelessWidget {
  const _LetterStones({required this.texts});
  final List<String> texts;

  static const _colors = [
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFFA855F7),
  ];

  @override
  Widget build(BuildContext context) {
    final n = texts.length;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < n; i++)
            Padding(
              padding: EdgeInsets.only(
                left: 3,
                right: 3,
                // Ortadakiler biraz yukarıda: kavis.
                bottom: n < 3
                    ? 0
                    : (1 - ((i - (n - 1) / 2).abs() / (n / 2))) * 10,
              ),
              child: Container(
                constraints: const BoxConstraints(minWidth: 34),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _colors[i % _colors.length],
                    width: 3,
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x55000000), offset: Offset(0, 3)),
                  ],
                ),
                child: ArabicText(
                  texts[i],
                  fontSize: 21,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                  color: Color.lerp(
                    _colors[i % _colors.length],
                    Colors.black,
                    0.35,
                  )!,
                ),
              ),
            ),
        ],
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

/// Kilitli adanın üstündeki sis bulutları.
class FogPainter extends CustomPainter {
  const FogPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h * 0.55);
    final fog = Paint()
      ..color = const Color(0xBBF1F5F9)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    for (final o in const [
      Offset(-0.28, -0.12),
      Offset(0.0, -0.22),
      Offset(0.28, -0.1),
      Offset(-0.14, 0.06),
      Offset(0.16, 0.08),
    ]) {
      canvas.drawCircle(c.translate(o.dx * w, o.dy * h), w * 0.15, fog);
    }
  }

  @override
  bool shouldRepaint(FogPainter old) => false;
}

/// Ada çizimi. [phase] 0..1 sürekli döngü (palmiye salınımı, dönme dolap,
/// yel değirmeni, kelebekler).
class IslandPainter extends CustomPainter {
  IslandPainter({required this.island, this.phase = 0, this.glow = 0});

  final IslandModel island;
  final double phase;
  final double glow;

  /// Çimen her adada doğal yeşil; adanın rengi hafifçe karışır.
  Color get color => Color.lerp(const Color(0xFF22C55E), island.color, 0.3)!;
  double get _t => phase * math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h * 0.6);

    _base(canvas, w, h, c);

    // Arka plan süsleri (taşların arkasında kalanlar)
    switch (island.id) {
      case 'island_1':
        _palm(canvas, c.translate(-w * 0.27, -h * 0.06), h * 0.42, 0);
        _palm(canvas, c.translate(w * 0.28, -h * 0.08), h * 0.36, 1);
      case 'island_2':
        _cave(canvas, c.translate(w * 0.02, -h * 0.13), w * 0.3);
        _palm(canvas, c.translate(-w * 0.3, -h * 0.04), h * 0.34, 2);
      case 'island_3':
        _palm(canvas, c.translate(w * 0.27, -h * 0.06), h * 0.42, 0);
        _hut(canvas, c.translate(-w * 0.2, -h * 0.12), w * 0.2);
      case 'island_4':
        _windmill(canvas, c.translate(w * 0.2, -h * 0.1), h * 0.4);
        _palm(canvas, c.translate(-w * 0.28, -h * 0.05), h * 0.32, 1);
      case 'island_5':
        _palm(canvas, c.translate(-w * 0.3, -h * 0.03), h * 0.4, 0);
        _palm(canvas, c.translate(-w * 0.12, -h * 0.12), h * 0.46, 1);
        _palm(canvas, c.translate(w * 0.26, -h * 0.07), h * 0.42, 2);
        _parrot(canvas, c.translate(-w * 0.1, -h * 0.5));
      case 'island_6':
        _dock(canvas, c.translate(w * 0.32, h * 0.1), w);
        _palm(canvas, c.translate(-w * 0.25, -h * 0.07), h * 0.4, 2);
      case 'island_11':
        _lighthouse(canvas, c.translate(w * 0.16, -h * 0.06), w);
        _palm(canvas, c.translate(-w * 0.28, -h * 0.03), h * 0.32, 0);
      case 'island_12':
        _ferrisWheel(canvas, c.translate(-w * 0.12, -h * 0.12), w * 0.26);
        _tent(canvas, c.translate(w * 0.22, -h * 0.06), w * 0.24);
        _balloons(canvas, c.translate(w * 0.36, -h * 0.4));
      default:
        // Hareke ve kelime adaları: çiçek bahçesi ve palmiyeler.
        _palm(
          canvas,
          c.translate(-w * 0.29, -h * 0.05),
          h * 0.38,
          island.index,
        );
        _palm(
          canvas,
          c.translate(w * 0.29, -h * 0.07),
          h * 0.34,
          island.index + 1,
        );
    }

    // Ön plan: çiçekler ve kumsal hayvanları
    final flowerColors = [
      const Color(0xFFF472B6),
      const Color(0xFFFDE047),
      Colors.white,
      const Color(0xFFFB923C),
      const Color(0xFFC084FC),
    ];
    final seed = island.index;
    for (var i = 0; i < 6; i++) {
      final a = (i / 6) * math.pi + 0.2 + seed * 0.3;
      final p = c.translate(
        math.cos(a) * w * 0.27,
        -h * 0.02 + math.sin(a) * h * 0.1,
      );
      _flower(canvas, p, flowerColors[(i + seed) % flowerColors.length], 4.5);
    }

    switch (island.index % 4) {
      case 0:
        _crab(canvas, c.translate(-w * 0.22, h * 0.15), _t);
        _starfish(canvas, c.translate(w * 0.25, h * 0.15), 7);
      case 1:
        _turtle(canvas, c.translate(w * 0.24, h * 0.14));
        _shell(canvas, c.translate(-w * 0.26, h * 0.13));
      case 2:
        _crab(canvas, c.translate(w * 0.22, h * 0.15), _t + 1);
        _shell(canvas, c.translate(-w * 0.2, h * 0.16));
      case 3:
        _starfish(canvas, c.translate(-w * 0.24, h * 0.14), 7);
        _turtle(canvas, c.translate(w * 0.22, h * 0.15));
    }

    // Kelebekler
    if (island.section != IslandSection.surahs) {
      for (var i = 0; i < 2; i++) {
        final bt = _t + i * 2.1;
        final p = c.translate(
          math.cos(bt) * w * 0.22 * (i.isEven ? 1 : -1),
          -h * 0.38 + math.sin(bt * 2) * h * 0.05,
        );
        _butterfly(
          canvas,
          p,
          bt * 6,
          i.isEven ? const Color(0xFFF472B6) : const Color(0xFFFACC15),
        );
      }
    }
  }

  // --- Ada gövdesi ------------------------------------------------------------

  Path _blob(Offset c, double rx, double ry, int seed, double wobble) {
    final path = Path();
    const n = 28;
    for (var i = 0; i <= n; i++) {
      final a = i / n * math.pi * 2;
      final k =
          1 +
          wobble *
              (math.sin(a * 3 + seed) * 0.6 + math.sin(a * 5 + seed * 2) * 0.4);
      final p = c + Offset(math.cos(a) * rx * k, math.sin(a) * ry * k);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  void _base(Canvas canvas, double w, double h, Offset c) {
    final seed = island.index;

    if (glow > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: c, width: w * 1.05, height: h * 0.62),
        Paint()
          ..color = AppColors.goldLight.withValues(alpha: 0.2 + glow * 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }

    // Sığ lagün
    final lagoon = Rect.fromCenter(
      center: c.translate(0, h * 0.06),
      width: w * 1.04,
      height: h * 0.7,
    );
    canvas.drawOval(
      lagoon,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF67E8F9), Color(0x8822D3EE), Color(0x0022D3EE)],
          stops: [0.55, 0.8, 1],
        ).createShader(lagoon),
    );
    // Köpük halkası (dalgalanır)
    final foam = _blob(
      c.translate(0, h * 0.04),
      w * 0.46 + math.sin(_t) * 1.5,
      h * 0.25 + math.sin(_t) * 1,
      seed,
      0.05,
    );
    canvas.drawPath(
      foam,
      Paint()
        ..color = const Color(0xCCFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Kumsal: yan yüz + üst yüz
    final sandSide = _blob(
      c.translate(0, h * 0.05),
      w * 0.44,
      h * 0.23,
      seed,
      0.06,
    );
    canvas.drawPath(sandSide, Paint()..color = const Color(0xFFD4A15A));
    final sandTop = _blob(c, w * 0.44, h * 0.22, seed, 0.06);
    canvas.drawPath(
      sandTop,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFDE68A), Color(0xFFF5C76A)],
        ).createShader(Rect.fromCenter(center: c, width: w, height: h * 0.4)),
    );
    // Kum benekleri
    final dot = Paint()..color = const Color(0x55B45309);
    for (var i = 0; i < 10; i++) {
      final a = i * 2.4 + seed;
      canvas.drawCircle(
        c + Offset(math.cos(a) * w * 0.36, math.sin(a) * h * 0.17),
        1.2,
        dot,
      );
    }

    // Kayalar
    final rock = Paint()..color = const Color(0xFF94A3B8);
    final rockLight = Paint()..color = const Color(0xFFCBD5E1);
    for (final o in [Offset(-w * 0.38, h * 0.04), Offset(w * 0.37, h * 0.06)]) {
      final r = Rect.fromCenter(
        center: c + o,
        width: w * 0.08,
        height: h * 0.05,
      );
      canvas.drawOval(r, rock);
      canvas.drawOval(
        Rect.fromCenter(
          center: r.center.translate(-2, -2),
          width: r.width * 0.5,
          height: r.height * 0.4,
        ),
        rockLight,
      );
    }

    // Çimenli tepe: yan yüz (koyu) + üst yüz
    final grassC = c.translate(0, -h * 0.03);
    final grassSide = _blob(
      grassC.translate(0, h * 0.035),
      w * 0.33,
      h * 0.155,
      seed + 3,
      0.08,
    );
    canvas.drawPath(
      grassSide,
      Paint()..color = Color.lerp(color, Colors.black, 0.3)!,
    );
    final grassTop = _blob(grassC, w * 0.33, h * 0.15, seed + 3, 0.08);
    canvas.drawPath(
      grassTop,
      Paint()
        ..shader =
            RadialGradient(
              center: const Alignment(-0.3, -0.5),
              radius: 1,
              colors: [
                Color.lerp(color, Colors.white, 0.35)!,
                color,
                Color.lerp(color, Colors.black, 0.1)!,
              ],
            ).createShader(
              Rect.fromCenter(
                center: grassC,
                width: w * 0.62,
                height: h * 0.24,
              ),
            ),
    );
    // Çimen tutamları
    final tuft = Paint()
      ..color = Color.lerp(color, Colors.black, 0.25)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 7; i++) {
      final a = i * 0.9 + seed;
      final p = grassC + Offset(math.cos(a) * w * 0.22, math.sin(a) * h * 0.07);
      canvas.drawLine(p, p.translate(-2, -5), tuft);
      canvas.drawLine(p, p.translate(0, -6), tuft);
      canvas.drawLine(p, p.translate(2, -5), tuft);
    }
  }

  // --- Süsler -----------------------------------------------------------------

  void _palm(Canvas canvas, Offset base, double height, int seed) {
    final sway = math.sin(_t + seed) * 3;
    final top = base.translate(sway + (seed.isEven ? 6 : -6), -height);
    final trunk = Path()
      ..moveTo(base.dx - 3.5, base.dy)
      ..quadraticBezierTo(
        base.dx + (seed.isEven ? 8 : -8),
        base.dy - height * 0.5,
        top.dx - 2,
        top.dy,
      )
      ..lineTo(top.dx + 2, top.dy)
      ..quadraticBezierTo(
        base.dx + (seed.isEven ? 12 : -4),
        base.dy - height * 0.5,
        base.dx + 3.5,
        base.dy,
      )
      ..close();
    canvas.drawPath(trunk, Paint()..color = const Color(0xFF92400E));
    // Gövde halkaları
    final ring = Paint()
      ..color = const Color(0xFF78350F)
      ..strokeWidth = 1.2;
    for (var i = 1; i < 6; i++) {
      final f = i / 6;
      final p = Offset.lerp(base, top, f)!;
      canvas.drawLine(p.translate(-3, 0), p.translate(3, -1), ring);
    }
    // Yapraklar
    final leaf = Paint()..color = const Color(0xFF16A34A);
    final leafDark = Paint()..color = const Color(0xFF15803D);
    for (var i = 0; i < 6; i++) {
      final a = -math.pi / 2 + (i - 2.5) * 0.62 + math.sin(_t * 1.5 + i) * 0.05;
      final len = height * (0.42 + (i.isEven ? 0.06 : 0));
      final tip =
          top +
          Offset(math.cos(a) * len, math.sin(a) * len * 0.75 + len * 0.35);
      final mid =
          top + Offset(math.cos(a) * len * 0.5, math.sin(a) * len * 0.5 - 6);
      final normal = Offset(-math.sin(a), math.cos(a)) * 5;
      final path = Path()
        ..moveTo(top.dx, top.dy)
        ..quadraticBezierTo(
          (mid + normal).dx,
          (mid + normal).dy,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          (mid - normal).dx,
          (mid - normal).dy,
          top.dx,
          top.dy,
        )
        ..close();
      canvas.drawPath(path, i.isEven ? leaf : leafDark);
    }
    final coco = Paint()..color = const Color(0xFF78350F);
    canvas.drawCircle(top.translate(-3, 3), 3, coco);
    canvas.drawCircle(top.translate(3, 4), 3, coco);
  }

  void _flower(Canvas canvas, Offset p, Color petal, double r) {
    final paint = Paint()..color = petal;
    for (var k = 0; k < 5; k++) {
      final a = k / 5 * math.pi * 2;
      canvas.drawCircle(
        p + Offset(math.cos(a) * r * 0.7, math.sin(a) * r * 0.7),
        r * 0.55,
        paint,
      );
    }
    canvas.drawCircle(p, r * 0.4, Paint()..color = const Color(0xFFF59E0B));
  }

  void _crab(Canvas canvas, Offset p, double t) {
    final walk = math.sin(t * 2) * 3;
    p = p.translate(walk, 0);
    final red = Paint()..color = const Color(0xFFEF4444);
    final leg = Paint()
      ..color = const Color(0xFFDC2626)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (final s in [-1.0, 1.0]) {
      for (var k = 0; k < 3; k++) {
        canvas.drawLine(
          p.translate(s * 5, 1 + k * 2.0),
          p.translate(s * 10, 4 + k * 2.5),
          leg,
        );
      }
      // Kıskaçlar
      canvas.drawCircle(p.translate(s * 9, -5), 3.2, red);
      canvas.drawLine(p.translate(s * 5, -2), p.translate(s * 8, -4), leg);
    }
    canvas.drawOval(Rect.fromCenter(center: p, width: 15, height: 10), red);
    for (final s in [-1.0, 1.0]) {
      canvas.drawLine(p.translate(s * 2.5, -4), p.translate(s * 3, -8), leg);
      canvas.drawCircle(
        p.translate(s * 3, -8.5),
        2,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        p.translate(s * 3, -8.5),
        1,
        Paint()..color = Colors.black,
      );
    }
  }

  void _starfish(Canvas canvas, Offset p, double r) {
    final path = Path();
    for (var k = 0; k < 10; k++) {
      final a = -math.pi / 2 + k * math.pi / 5;
      final rr = k.isEven ? r : r * 0.45;
      final pt = p + Offset(math.cos(a) * rr, math.sin(a) * rr);
      k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = const Color(0xFFF97316));
    canvas.drawCircle(p, 1.3, Paint()..color = const Color(0xFFFED7AA));
  }

  void _shell(Canvas canvas, Offset p) {
    final r = Rect.fromCenter(center: p, width: 13, height: 11);
    canvas.drawArc(
      r,
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFFBCFE8),
    );
    final line = Paint()
      ..color = const Color(0xFFEC4899)
      ..strokeWidth = 1;
    for (var k = -2; k <= 2; k++) {
      canvas.drawLine(p, p + Offset(k * 2.6, -5), line);
    }
  }

  void _turtle(Canvas canvas, Offset p) {
    final skin = Paint()..color = const Color(0xFF86EFAC);
    canvas.drawCircle(p.translate(10, -1), 3.6, skin);
    for (final o in const [
      Offset(-6, 5),
      Offset(6, 5),
      Offset(-6, -5),
      Offset(6, -5),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: p + o, width: 6, height: 4),
        skin,
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: p, width: 18, height: 12),
      Paint()..color = const Color(0xFF15803D),
    );
    canvas.drawCircle(p, 3, Paint()..color = const Color(0xFF65A30D));
    canvas.drawCircle(p.translate(11, -2), 0.9, Paint()..color = Colors.black);
  }

  void _butterfly(Canvas canvas, Offset p, double flap, Color col) {
    final open = 0.4 + (math.sin(flap) + 1) / 2 * 0.6;
    final wing = Paint()..color = col;
    for (final s in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: p.translate(s * 3.5 * open, -2),
          width: 7 * open,
          height: 7,
        ),
        wing,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: p.translate(s * 3 * open, 3),
          width: 5 * open,
          height: 5,
        ),
        wing,
      );
    }
    canvas.drawLine(
      p.translate(0, -4),
      p.translate(0, 5),
      Paint()
        ..color = const Color(0xFF1F2937)
        ..strokeWidth = 1.5,
    );
  }

  void _parrot(Canvas canvas, Offset p) {
    final bob = math.sin(_t * 2) * 1.5;
    p = p.translate(0, bob);
    canvas.drawOval(
      Rect.fromCenter(center: p, width: 10, height: 15),
      Paint()..color = const Color(0xFFEF4444),
    );
    canvas.drawPath(
      Path()
        ..moveTo(p.dx - 2, p.dy + 5)
        ..lineTo(p.dx - 5, p.dy + 15)
        ..lineTo(p.dx + 2, p.dy + 7)
        ..close(),
      Paint()..color = const Color(0xFF3B82F6),
    );
    canvas.drawOval(
      Rect.fromCenter(center: p.translate(2, 1), width: 6, height: 9),
      Paint()..color = const Color(0xFFFACC15),
    );
    canvas.drawCircle(
      p.translate(1, -6),
      4.5,
      Paint()..color = const Color(0xFFEF4444),
    );
    canvas.drawCircle(p.translate(2, -7), 1.4, Paint()..color = Colors.white);
    canvas.drawCircle(p.translate(2.3, -7), 0.7, Paint()..color = Colors.black);
    canvas.drawPath(
      Path()
        ..moveTo(p.dx + 4.5, p.dy - 7)
        ..quadraticBezierTo(p.dx + 8.5, p.dy - 6, p.dx + 5, p.dy - 3)
        ..close(),
      Paint()..color = const Color(0xFF1F2937),
    );
  }

  void _cave(Canvas canvas, Offset p, double w) {
    final rock = Path()
      ..moveTo(p.dx - w / 2, p.dy + w * 0.2)
      ..quadraticBezierTo(p.dx - w * 0.5, p.dy - w * 0.55, p.dx, p.dy - w * 0.6)
      ..quadraticBezierTo(
        p.dx + w * 0.55,
        p.dy - w * 0.5,
        p.dx + w / 2,
        p.dy + w * 0.2,
      )
      ..close();
    canvas.drawPath(
      rock,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFA8A29E), Color(0xFF57534E)],
        ).createShader(Rect.fromCenter(center: p, width: w, height: w)),
    );
    final mouth = Path()
      ..moveTo(p.dx - w * 0.2, p.dy + w * 0.2)
      ..quadraticBezierTo(
        p.dx - w * 0.2,
        p.dy - w * 0.25,
        p.dx,
        p.dy - w * 0.26,
      )
      ..quadraticBezierTo(
        p.dx + w * 0.2,
        p.dy - w * 0.25,
        p.dx + w * 0.2,
        p.dy + w * 0.2,
      )
      ..close();
    canvas.drawPath(mouth, Paint()..color = const Color(0xFF1C1917));
    // Parlayan noktalar: "Nokta Mağarası"
    for (var k = 0; k < 3; k++) {
      final tw = (math.sin(_t * 3 + k * 2) + 1) / 2;
      canvas.drawCircle(
        p.translate((k - 1) * w * 0.09, -w * 0.05 + (k.isEven ? 0 : -w * 0.06)),
        2.2,
        Paint()..color = Color.fromRGBO(253, 224, 71, 0.4 + tw * 0.6),
      );
    }
  }

  void _hut(Canvas canvas, Offset p, double w) {
    canvas.drawRect(
      Rect.fromCenter(
        center: p.translate(0, w * 0.15),
        width: w * 0.7,
        height: w * 0.45,
      ),
      Paint()..color = const Color(0xFFD97706),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: p.translate(0, w * 0.22),
        width: w * 0.2,
        height: w * 0.3,
      ),
      Paint()..color = const Color(0xFF78350F),
    );
    final roof = Path()
      ..moveTo(p.dx - w * 0.5, p.dy)
      ..lineTo(p.dx, p.dy - w * 0.45)
      ..lineTo(p.dx + w * 0.5, p.dy)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFFCA8A04));
    final straw = Paint()
      ..color = const Color(0xFFA16207)
      ..strokeWidth = 1;
    for (var k = 1; k < 4; k++) {
      canvas.drawLine(
        p.translate(-w * 0.5 + k * w * 0.125, -k * w * 0.1),
        p.translate(w * 0.5 - k * w * 0.125, -k * w * 0.1),
        straw,
      );
    }
  }

  void _windmill(Canvas canvas, Offset base, double h) {
    final tower = Path()
      ..moveTo(base.dx - h * 0.12, base.dy)
      ..lineTo(base.dx - h * 0.06, base.dy - h * 0.7)
      ..lineTo(base.dx + h * 0.06, base.dy - h * 0.7)
      ..lineTo(base.dx + h * 0.12, base.dy)
      ..close();
    canvas.drawPath(tower, Paint()..color = const Color(0xFFFEF3C7));
    canvas.drawRect(
      Rect.fromCenter(
        center: base.translate(0, -h * 0.12),
        width: h * 0.08,
        height: h * 0.16,
      ),
      Paint()..color = const Color(0xFF92400E),
    );
    final hub = base.translate(0, -h * 0.7);
    final blade = Paint()..color = const Color(0xFFEF4444);
    for (var k = 0; k < 4; k++) {
      final a = _t * 2 + k * math.pi / 2;
      canvas.save();
      canvas.translate(hub.dx, hub.dy);
      canvas.rotate(a);
      canvas.drawRect(Rect.fromLTWH(-h * 0.035, 0, h * 0.07, h * 0.36), blade);
      canvas.drawRect(
        Rect.fromLTWH(-h * 0.035, h * 0.06, h * 0.07, h * 0.04),
        Paint()..color = Colors.white,
      );
      canvas.restore();
    }
    canvas.drawCircle(hub, h * 0.04, Paint()..color = const Color(0xFF78350F));
  }

  void _dock(Canvas canvas, Offset p, double w) {
    final plank = Paint()..color = const Color(0xFFB45309);
    canvas.drawRect(
      Rect.fromLTWH(p.dx - w * 0.12, p.dy - 4, w * 0.2, 7),
      plank,
    );
    for (var k = 0; k < 3; k++) {
      canvas.drawRect(
        Rect.fromLTWH(p.dx - w * 0.1 + k * w * 0.07, p.dy, 3, 8),
        Paint()..color = const Color(0xFF78350F),
      );
    }
    // Yelkenli
    final bob = math.sin(_t * 2) * 1.5;
    final boat = p.translate(w * 0.09, 10 + bob);
    final hull = Path()
      ..moveTo(boat.dx - 14, boat.dy)
      ..lineTo(boat.dx + 14, boat.dy)
      ..lineTo(boat.dx + 9, boat.dy + 7)
      ..lineTo(boat.dx - 9, boat.dy + 7)
      ..close();
    canvas.drawPath(hull, Paint()..color = const Color(0xFF1D4ED8));
    canvas.drawLine(
      boat,
      boat.translate(0, -28),
      Paint()
        ..color = const Color(0xFF78350F)
        ..strokeWidth = 2,
    );
    canvas.drawPath(
      Path()
        ..moveTo(boat.dx + 1, boat.dy - 27)
        ..lineTo(boat.dx + 14, boat.dy - 3)
        ..lineTo(boat.dx + 1, boat.dy - 3)
        ..close(),
      Paint()..color = Colors.white,
    );
    canvas.drawPath(
      Path()
        ..moveTo(boat.dx - 1, boat.dy - 22)
        ..lineTo(boat.dx - 11, boat.dy - 3)
        ..lineTo(boat.dx - 1, boat.dy - 3)
        ..close(),
      Paint()..color = const Color(0xFFF87171),
    );
  }

  void _lighthouse(Canvas canvas, Offset base, double w) {
    final body = Path()
      ..moveTo(base.dx - w * 0.06, base.dy)
      ..lineTo(base.dx - w * 0.035, base.dy - w * 0.34)
      ..lineTo(base.dx + w * 0.035, base.dy - w * 0.34)
      ..lineTo(base.dx + w * 0.06, base.dy)
      ..close();
    canvas.drawPath(body, Paint()..color = Colors.white);
    canvas.save();
    canvas.clipPath(body);
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          base.dx - w * 0.07,
          base.dy - w * (0.08 + i * 0.1),
          w * 0.14,
          w * 0.045,
        ),
        Paint()..color = AppColors.error,
      );
    }
    canvas.restore();
    final lamp = base.translate(0, -w * 0.37);
    // Dönen ışık
    final a = _t;
    final dir = Offset(math.cos(a), math.sin(a) * 0.35);
    final beam = Path()
      ..moveTo(lamp.dx, lamp.dy)
      ..lineTo(
        lamp.dx + dir.dx * w * 0.45 - dir.dy * 14,
        lamp.dy + dir.dy * w * 0.45 - 12,
      )
      ..lineTo(
        lamp.dx + dir.dx * w * 0.45 + dir.dy * 14,
        lamp.dy + dir.dy * w * 0.45 + 12,
      )
      ..close();
    canvas.drawPath(
      beam,
      Paint()..color = AppColors.goldLight.withValues(alpha: 0.35),
    );
    canvas.drawRect(
      Rect.fromCenter(center: lamp, width: w * 0.08, height: w * 0.06),
      Paint()..color = AppColors.goldLight,
    );
    canvas.drawArc(
      Rect.fromCircle(center: lamp.translate(0, -w * 0.03), radius: w * 0.05),
      math.pi,
      math.pi,
      true,
      Paint()..color = AppColors.error,
    );
  }

  void _ferrisWheel(Canvas canvas, Offset base, double r) {
    final hub = base.translate(0, -r * 1.05);
    final frame = Paint()
      ..color = const Color(0xFF7C3AED)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(base.translate(-r * 0.5, 0), hub, frame);
    canvas.drawLine(base.translate(r * 0.5, 0), hub, frame);
    canvas.drawCircle(hub, r, frame);
    const cabins = [
      Color(0xFFEF4444),
      Color(0xFFF59E0B),
      Color(0xFF10B981),
      Color(0xFF3B82F6),
      Color(0xFFEC4899),
      Color(0xFFFACC15),
    ];
    final spoke = Paint()
      ..color = const Color(0xFFA78BFA)
      ..strokeWidth = 1.5;
    for (var k = 0; k < 6; k++) {
      final a = _t + k * math.pi / 3;
      final p = hub + Offset(math.cos(a) * r, math.sin(a) * r);
      canvas.drawLine(hub, p, spoke);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: p.translate(0, 5), width: 10, height: 9),
          const Radius.circular(3),
        ),
        Paint()..color = cabins[k],
      );
    }
    canvas.drawCircle(hub, 3.5, Paint()..color = const Color(0xFFFACC15));
  }

  void _tent(Canvas canvas, Offset base, double w) {
    final body = Rect.fromLTWH(
      base.dx - w / 2,
      base.dy - w * 0.45,
      w,
      w * 0.45,
    );
    canvas.drawRect(body, Paint()..color = Colors.white);
    for (var k = 0; k < 5; k += 2) {
      canvas.drawRect(
        Rect.fromLTWH(body.left + k * w / 5, body.top, w / 5, body.height),
        Paint()..color = const Color(0xFFEF4444),
      );
    }
    final roof = Path()
      ..moveTo(base.dx - w * 0.6, body.top)
      ..lineTo(base.dx, body.top - w * 0.45)
      ..lineTo(base.dx + w * 0.6, body.top)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFFDC2626));
    final flagTop = Offset(base.dx, body.top - w * 0.45);
    canvas.drawLine(
      flagTop,
      flagTop.translate(0, -10),
      Paint()
        ..color = const Color(0xFF78350F)
        ..strokeWidth = 1.5,
    );
    final wave = math.sin(_t * 3) * 2;
    canvas.drawPath(
      Path()
        ..moveTo(flagTop.dx, flagTop.dy - 10)
        ..lineTo(flagTop.dx + 9, flagTop.dy - 8 + wave)
        ..lineTo(flagTop.dx, flagTop.dy - 5)
        ..close(),
      Paint()..color = const Color(0xFFFACC15),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: base.translate(0, 0),
        width: w * 0.3,
        height: w * 0.5,
      ),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFF7F1D1D),
    );
  }

  void _balloons(Canvas canvas, Offset p) {
    const cols = [Color(0xFFEF4444), Color(0xFF3B82F6), Color(0xFFFACC15)];
    final string = Paint()
      ..color = const Color(0xAAFFFFFF)
      ..strokeWidth = 1;
    for (var k = 0; k < 3; k++) {
      final b = p.translate(
        (k - 1) * 9.0,
        math.sin(_t * 2 + k) * 2 - (k == 1 ? 6 : 0),
      );
      canvas.drawLine(b.translate(0, 7), p.translate(0, 26), string);
      canvas.drawOval(
        Rect.fromCenter(center: b, width: 11, height: 14),
        Paint()..color = cols[k],
      );
      canvas.drawCircle(
        b.translate(-2, -3),
        1.5,
        Paint()..color = const Color(0x99FFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(IslandPainter old) =>
      old.phase != phase || old.glow != glow || old.island != island;
}
