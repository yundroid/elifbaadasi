import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/game_pools.dart';
import '../../../models/island_model.dart';
import '../../../shared/ambient_clock.dart';
import '../../../shared/widgets/confetti_overlay.dart';
import 'letter_holders.dart';

/// Haritadaki ada. Her adanın kendi şekli ve teması var (kumsal, mağara,
/// koy, orman, hazine sandığı, dağ, çiçek bahçesi...). O adada öğretilen
/// harfler temaya uygun taşıyıcıların üstünde durur: çiçek, kaplumbağa,
/// deniz kabuğu, rüzgâr gülü, altın, bayrak, sincap, balon, kitap.
class IslandTile extends StatelessWidget {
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

  static const _greyscale = ColorFilter.matrix([
    0.33, 0.59, 0.11, 0, 20, //
    0.33, 0.59, 0.11, 0, 20, //
    0.33, 0.59, 0.11, 0, 20, //
    0, 0, 0, 0.8, 0,
  ]);

  static const _holderColors = [
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFFA855F7),
  ];

  @override
  Widget build(BuildContext context) {
    final locked = !unlocked;
    final badges = GamePools.badges(island);
    final theme = IslandTheme.of(island);
    final slots = theme.slots(badges.length);

    Widget content = Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: AmbientBuilder(
              builder: (context, t) {
                final phase = (t / 6) % 1;
                final glow = isCurrent && !locked
                    ? (math.sin(t * math.pi) + 1) / 2
                    : 0.0;
                return CustomPaint(
                  painter: IslandPainter(
                    island: island,
                    phase: phase,
                    glow: glow,
                  ),
                );
              },
            ),
          ),
        ),
        for (var i = 0; i < badges.length; i++)
          Align(
            alignment: slots[i],
            child: LetterHolder(
              text: badges[i],
              style: theme.holder,
              color: _holderColors[i % _holderColors.length],
              size: theme.holderSize,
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
          '${island.number}. ada: ${island.title}${locked ? ', kilitli' : ''}',
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            SizedBox(
              height: 28,
              child: completed || stars > 0
                  ? StarRow(stars: stars, size: 24)
                  : null,
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: content),
                  if (completed)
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
            _Sign(text: '${island.number}. ${island.title}', dimmed: locked),
          ],
        ),
      ),
    );
  }
}

/// Henüz yapılmamış, sisler içindeki "yakında" adası.
class ComingSoonTile extends StatelessWidget {
  const ComingSoonTile({super.key, required this.island, required this.onTap});

  final ComingSoonIsland island;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final model = IslandModel(
      id: island.id,
      index: 20,
      title: island.title,
      emoji: island.emoji,
      section: IslandSection.funfair,
      color: island.color,
    );
    return Semantics(
      button: true,
      label: '${island.title}, yakında',
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            const SizedBox(height: 28),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: ColorFiltered(
                      colorFilter: const ColorFilter.matrix([
                        0.6, 0.3, 0.1, 0, 30, //
                        0.2, 0.7, 0.1, 0, 30, //
                        0.2, 0.3, 0.5, 0, 40, //
                        0, 0, 0, 0.9, 0,
                      ]),
                      child: CustomPaint(painter: IslandPainter(island: model)),
                    ),
                  ),
                  // İnşaat iskelesi
                  const Positioned.fill(
                    child: CustomPaint(painter: _ScaffoldPainter()),
                  ),
                  const Positioned.fill(
                    child: CustomPaint(painter: FogPainter()),
                  ),
                  Align(
                    alignment: const Alignment(0, 0.08),
                    child: Opacity(
                      opacity: 0.85,
                      child: Text(
                        island.emoji,
                        style: const TextStyle(fontSize: 46),
                      ),
                    ),
                  ),
                  // Hafifçe zıplayan "yakında" tabelası
                  Align(
                    alignment: const Alignment(0, -0.62),
                    child: AmbientBuilder(
                      builder: (_, t) => Transform.translate(
                        offset: Offset(0, math.sin(t * 2.2) * 4),
                        child: Transform.rotate(angle: -0.06, child: child),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _Sign(text: island.title, dimmed: true),
          ],
        ),
      ),
    );
  }

  static const child = DecoratedBox(
    decoration: BoxDecoration(
      color: Color(0xFFFACC15),
      borderRadius: BorderRadius.all(Radius.circular(10)),
      border: Border.fromBorderSide(
        BorderSide(color: Color(0xFF1F2937), width: 2.5),
      ),
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Text(
        '🚧 YAKINDA',
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 14,
          color: Color(0xFF1F2937),
        ),
      ),
    ),
  );
}

class _ScaffoldPainter extends CustomPainter {
  const _ScaffoldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wood = Paint()
      ..color = const Color(0xFFB45309)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final left = w * 0.28;
    final right = w * 0.72;
    final top = h * 0.3;
    final bottom = h * 0.62;
    canvas.drawLine(Offset(left, top), Offset(left, bottom), wood);
    canvas.drawLine(Offset(right, top), Offset(right, bottom), wood);
    for (var k = 0; k < 3; k++) {
      final y = top + (bottom - top) * k / 2;
      canvas.drawLine(Offset(left, y), Offset(right, y), wood);
    }
    canvas.drawLine(
      Offset(left, top),
      Offset(right, bottom),
      wood..strokeWidth = 2,
    );
    // Vinç
    final crane = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.82, bottom),
      Offset(w * 0.82, h * 0.12),
      crane,
    );
    canvas.drawLine(
      Offset(w * 0.55, h * 0.14),
      Offset(w * 0.9, h * 0.14),
      crane,
    );
    canvas.drawLine(
      Offset(w * 0.6, h * 0.14),
      Offset(w * 0.6, h * 0.24),
      Paint()
        ..color = const Color(0xFF475569)
        ..strokeWidth = 1.5,
    );
    // Trafik konileri
    for (final x in [0.22, 0.78]) {
      final base = Offset(w * x, h * 0.72);
      canvas.drawPath(
        Path()
          ..moveTo(base.dx - 7, base.dy)
          ..lineTo(base.dx, base.dy - 16)
          ..lineTo(base.dx + 7, base.dy)
          ..close(),
        Paint()..color = const Color(0xFFF97316),
      );
      canvas.drawLine(
        base.translate(-4, -7),
        base.translate(4, -7),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(_ScaffoldPainter old) => false;
}

/// Adanın harf taşıyıcısı ve taşıyıcıların yerleri.
class IslandTheme {
  const IslandTheme(
    this.holder, {
    this.holderSize = 38,
    this.layout = IslandLayout.grass,
  });

  final HolderStyle holder;
  final double holderSize;
  final IslandLayout layout;

  static IslandTheme of(IslandModel island) => switch (island.id) {
    'island_1' => const IslandTheme(HolderStyle.flower),
    'island_2' => const IslandTheme(
      HolderStyle.turtle,
      holderSize: 34,
      layout: IslandLayout.beach,
    ),
    'island_3' => const IslandTheme(
      HolderStyle.shell,
      holderSize: 36,
      layout: IslandLayout.beach,
    ),
    'island_4' => const IslandTheme(
      HolderStyle.pinwheel,
      holderSize: 36,
      layout: IslandLayout.tall,
    ),
    'island_5' => const IslandTheme(
      HolderStyle.coin,
      holderSize: 34,
      layout: IslandLayout.chest,
    ),
    'island_6' => const IslandTheme(
      HolderStyle.flag,
      holderSize: 34,
      layout: IslandLayout.mountain,
    ),
    'island_7' => const IslandTheme(
      HolderStyle.sunflower,
      holderSize: 40,
      layout: IslandLayout.tall,
    ),
    'island_13' => const IslandTheme(
      HolderStyle.butterfly,
      holderSize: 34,
      layout: IslandLayout.tall,
    ),
    'island_8' => const IslandTheme(HolderStyle.squirrel, holderSize: 40),
    'island_9' => const IslandTheme(
      HolderStyle.balloon,
      holderSize: 40,
      layout: IslandLayout.sky,
    ),
    'island_10' => const IslandTheme(HolderStyle.book, holderSize: 40),
    _ => const IslandTheme(HolderStyle.flower),
  };

  List<Alignment> slots(int n) {
    List<Alignment> rows(
      List<double> back,
      double by,
      List<double> front,
      double fy,
    ) => [
      for (final x in back) Alignment(x, by),
      for (final x in front) Alignment(x, fy),
    ];
    final (backY, frontY) = switch (layout) {
      IslandLayout.grass => (-0.02, 0.4),
      IslandLayout.beach => (0.3, 0.62),
      IslandLayout.tall => (-0.2, 0.32),
      IslandLayout.chest => (0.2, 0.58),
      IslandLayout.sky => (-0.55, -0.15),
      IslandLayout.mountain => (0.0, 0.0),
    };
    if (layout == IslandLayout.mountain) {
      // Dağın yamaçlarına dikilmiş bayraklar.
      const m = [
        Alignment(-0.62, 0.3),
        Alignment(-0.32, -0.12),
        Alignment(0.02, -0.5),
        Alignment(0.34, -0.12),
        Alignment(0.64, 0.3),
      ];
      return n >= 5 ? m : m.sublist(0, n);
    }
    return switch (n) {
      5 => rows([-0.52, 0, 0.52], backY, [-0.27, 0.27], frontY),
      4 => rows([-0.3, 0.3], backY, [-0.3, 0.3], frontY),
      3 => rows([-0.45, 0, 0.45], (backY + frontY) / 2, const [], 0),
      2 => rows([-0.3, 0.3], (backY + frontY) / 2, const [], 0),
      1 => [Alignment(0, (backY + frontY) / 2)],
      _ => const [],
    };
  }
}

enum IslandLayout { grass, beach, tall, chest, sky, mountain }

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
/// kelebekler).
class IslandPainter extends CustomPainter {
  IslandPainter({required this.island, this.phase = 0, this.glow = 0});

  final IslandModel island;
  final double phase;
  final double glow;

  /// Çimen rengi: temaya göre doğal tonlar.
  Color get color => switch (island.id) {
    'island_2' => const Color(0xFF6B8F71), // kayalık
    'island_4' => const Color(0xFF15803D), // orman
    'island_7' => const Color(0xFF4ADE80), // çayır
    'island_9' => const Color(0xFF86EFAC),
    _ => Color.lerp(const Color(0xFF22C55E), island.color, 0.25)!,
  };

  double get _t => phase * math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h * 0.6);

    _base(canvas, w, h, c);

    switch (island.id) {
      case 'island_1': // Başlangıç Kumsalı: palmiyeler, çiçekler
        _palm(canvas, c.translate(-w * 0.34, -h * 0.02), h * 0.42, 0);
        _palm(canvas, c.translate(w * 0.35, -h * 0.04), h * 0.38, 1);
        _flowers(canvas, c, w, h, 8);
        _crab(canvas, c.translate(-w * 0.3, h * 0.17), _t);
        _starfish(canvas, c.translate(w * 0.3, h * 0.17), 7);
      case 'island_2': // Nokta Mağarası: kayalık ada, mağara
        _rockyHill(canvas, c.translate(0, -h * 0.06), w);
        _cave(canvas, c.translate(0, -h * 0.08), w * 0.34);
        _palm(canvas, c.translate(w * 0.36, -h * 0.02), h * 0.32, 2);
      case 'island_3': // Dalga Koyu: kulübe, palmiye, kayık
        _hut(canvas, c.translate(-w * 0.18, -h * 0.1), w * 0.24);
        _palm(canvas, c.translate(w * 0.22, -h * 0.08), h * 0.44, 0);
        _palm(canvas, c.translate(-w * 0.38, -h * 0.02), h * 0.3, 1);
        _starfish(canvas, c.translate(w * 0.38, h * 0.1), 6);
        _shell(canvas, c.translate(-w * 0.4, h * 0.08));
      case 'island_4': // Rüzgar Tepesi: orman
        for (final (dx, dy, s) in const [
          (-0.36, -0.06, 0.34),
          (-0.18, -0.14, 0.44),
          (0.02, -0.17, 0.5),
          (0.2, -0.14, 0.42),
          (0.37, -0.05, 0.34),
        ]) {
          _pine(canvas, c.translate(w * dx, h * dy), h * s);
        }
        _roundTree(
          canvas,
          c.translate(-w * 0.28, h * 0.05),
          h * 0.22,
          const Color(0xFF65A30D),
        );
        _roundTree(
          canvas,
          c.translate(w * 0.3, h * 0.06),
          h * 0.2,
          const Color(0xFF4D7C0F),
        );
      case 'island_5': // Hazine Ormanı: dev hazine sandığı
        _palm(canvas, c.translate(-w * 0.36, -h * 0.04), h * 0.4, 0);
        _palm(canvas, c.translate(w * 0.36, -h * 0.05), h * 0.38, 1);
        _chest(canvas, c.translate(0, -h * 0.02), w * 0.56);
        _parrot(canvas, c.translate(-w * 0.32, -h * 0.47));
      case 'island_6': // Zirve Limanı: dağ
        _mountain(canvas, c.translate(0, h * 0.02), w, h);
        _dock(canvas, c.translate(w * 0.36, h * 0.12), w);
      case 'island_7': // Üstün · Esre · Ötre: ayçiçeği tarlası
        _flowers(canvas, c, w, h, 12);
        _butterflies(canvas, c, w, h);
      case 'island_13': // Tenvin: mantarlı kelebek vadisi
        _mushroom(
          canvas,
          c.translate(-w * 0.32, -h * 0.04),
          h * 0.2,
          const Color(0xFFEF4444),
        );
        _mushroom(
          canvas,
          c.translate(w * 0.33, -h * 0.03),
          h * 0.16,
          const Color(0xFFF97316),
        );
        _mushroom(
          canvas,
          c.translate(w * 0.05, -h * 0.17),
          h * 0.13,
          const Color(0xFFA855F7),
        );
        _flowers(canvas, c, w, h, 9);
      case 'island_8': // Cezm ve Şedde: meşe ağaçları, sincaplar
        _roundTree(
          canvas,
          c.translate(-w * 0.3, -h * 0.12),
          h * 0.34,
          const Color(0xFF16A34A),
        );
        _roundTree(
          canvas,
          c.translate(w * 0.3, -h * 0.12),
          h * 0.32,
          const Color(0xFF15803D),
        );
        _roundTree(
          canvas,
          c.translate(0, -h * 0.2),
          h * 0.38,
          const Color(0xFF22C55E),
        );
        _flowers(canvas, c, w, h, 5);
      case 'island_9': // Med Harfleri: çayır ve gökkuşağı
        _rainbow(canvas, c.translate(0, -h * 0.02), w * 0.36);
        _flowers(canvas, c, w, h, 10);
        _butterflies(canvas, c, w, h);
      case 'island_10': // Kelimeler Adası
        _turtle(canvas, c.translate(w * 0.3, h * 0.18));
        _palm(canvas, c.translate(-w * 0.36, -h * 0.02), h * 0.38, 0);
        _palm(canvas, c.translate(w * 0.36, -h * 0.03), h * 0.34, 1);
        _flowers(canvas, c, w, h, 6);
      case 'island_11':
        _lighthouse(canvas, c.translate(w * 0.16, -h * 0.06), w);
        _palm(canvas, c.translate(-w * 0.28, -h * 0.03), h * 0.32, 0);
        _crab(canvas, c.translate(-w * 0.1, h * 0.16), _t);
      case 'island_12':
        _ferrisWheel(canvas, c.translate(-w * 0.12, -h * 0.12), w * 0.26);
        _tent(canvas, c.translate(w * 0.22, -h * 0.06), w * 0.24);
        _balloons(canvas, c.translate(w * 0.36, -h * 0.4));
        _flowers(canvas, c, w, h, 4);
    }
  }

  void _flowers(Canvas canvas, Offset c, double w, double h, int n) {
    const cols = [
      Color(0xFFF472B6),
      Color(0xFFFDE047),
      Colors.white,
      Color(0xFFFB923C),
      Color(0xFFC084FC),
      Color(0xFFF87171),
    ];
    final seed = island.index;
    for (var i = 0; i < n; i++) {
      final a = (i / n) * math.pi * 2 + seed * 0.7;
      final p = c.translate(
        math.cos(a) * w * 0.27,
        -h * 0.03 + math.sin(a) * h * 0.11,
      );
      _flower(canvas, p, cols[(i + seed) % cols.length], 4.2);
    }
  }

  void _butterflies(Canvas canvas, Offset c, double w, double h) {
    for (var i = 0; i < 2; i++) {
      final bt = _t + i * 2.1;
      final p = c.translate(
        math.cos(bt) * w * 0.3 * (i.isEven ? 1 : -1),
        -h * 0.42 + math.sin(bt * 2) * h * 0.05,
      );
      _butterfly(
        canvas,
        p,
        bt * 6,
        i.isEven ? const Color(0xFFF472B6) : const Color(0xFFFACC15),
      );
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

  void _pine(Canvas canvas, Offset base, double height) {
    canvas.drawRect(
      Rect.fromCenter(
        center: base.translate(0, -height * 0.08),
        width: 4,
        height: height * 0.18,
      ),
      Paint()..color = const Color(0xFF78350F),
    );
    const cols = [Color(0xFF14532D), Color(0xFF166534), Color(0xFF15803D)];
    for (var k = 0; k < 3; k++) {
      final y = base.dy - height * (0.15 + k * 0.25);
      final hw = height * (0.3 - k * 0.07);
      final sway = math.sin(_t + base.dx) * 1.2 * k;
      canvas.drawPath(
        Path()
          ..moveTo(base.dx - hw, y)
          ..lineTo(base.dx + sway, y - height * 0.4)
          ..lineTo(base.dx + hw, y)
          ..close(),
        Paint()..color = cols[k],
      );
    }
  }

  void _roundTree(Canvas canvas, Offset base, double height, Color leaf) {
    canvas.drawRect(
      Rect.fromCenter(
        center: base.translate(0, -height * 0.2),
        width: 6,
        height: height * 0.4,
      ),
      Paint()..color = const Color(0xFF92400E),
    );
    final c = base.translate(0, -height * 0.62);
    final r = height * 0.36;
    final light = Color.lerp(leaf, Colors.white, 0.25)!;
    for (final o in [
      Offset(-r * 0.5, r * 0.15),
      Offset(r * 0.5, r * 0.15),
      Offset.zero,
      Offset(0, -r * 0.4),
    ]) {
      canvas.drawCircle(c + o, r * 0.65, Paint()..color = leaf);
    }
    canvas.drawCircle(
      c.translate(-r * 0.25, -r * 0.3),
      r * 0.3,
      Paint()..color = light,
    );
    // Meyveler
    for (final o in [
      Offset(-r * 0.4, r * 0.1),
      Offset(r * 0.45, -r * 0.05),
      Offset(r * 0.05, r * 0.35),
    ]) {
      canvas.drawCircle(c + o, 2.4, Paint()..color = const Color(0xFFEF4444));
    }
  }

  void _rockyHill(Canvas canvas, Offset c, double w) {
    final rock = Path()
      ..moveTo(c.dx - w * 0.36, c.dy + w * 0.05)
      ..lineTo(c.dx - w * 0.26, c.dy - w * 0.16)
      ..lineTo(c.dx - w * 0.1, c.dy - w * 0.26)
      ..lineTo(c.dx + w * 0.12, c.dy - w * 0.27)
      ..lineTo(c.dx + w * 0.28, c.dy - w * 0.14)
      ..lineTo(c.dx + w * 0.36, c.dy + w * 0.05)
      ..close();
    canvas.drawPath(
      rock,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD6D3D1), Color(0xFF78716C)],
        ).createShader(Rect.fromCenter(center: c, width: w, height: w * 0.6)),
    );
    final crack = Paint()
      ..color = const Color(0x6644403C)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      c.translate(-w * 0.2, -w * 0.1),
      c.translate(-w * 0.14, -w * 0.02),
      crack,
    );
    canvas.drawLine(
      c.translate(w * 0.18, -w * 0.12),
      c.translate(w * 0.24, -w * 0.03),
      crack,
    );
  }

  void _chest(Canvas canvas, Offset c, double cw) {
    final ch = cw * 0.5;
    final body = Rect.fromCenter(
      center: c.translate(0, -ch * 0.1),
      width: cw,
      height: ch,
    );
    // Açık kapak (arkada)
    final lid = Path()
      ..moveTo(body.left + 4, body.top)
      ..lineTo(body.left + cw * 0.1, body.top - ch * 0.75)
      ..lineTo(body.right - cw * 0.1, body.top - ch * 0.75)
      ..lineTo(body.right - 4, body.top)
      ..close();
    canvas.drawPath(lid, Paint()..color = const Color(0xFF7C2D12));
    canvas.drawPath(
      lid,
      Paint()
        ..color = const Color(0xFFFACC15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // Altın yığını ve parıltı
    final glowA = (math.sin(_t * 2) + 1) / 2;
    canvas.drawOval(
      Rect.fromCenter(
        center: body.topCenter.translate(0, 2),
        width: cw * 0.9,
        height: ch * 0.5,
      ),
      Paint()
        ..color = Color.fromRGBO(253, 224, 71, 0.4 + glowA * 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: body.topCenter.translate(0, 2),
        width: cw * 0.9,
        height: ch * 0.4,
      ),
      Paint()..color = const Color(0xFFFBBF24),
    );
    // Gövde
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(6)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB45309), Color(0xFF7C2D12)],
        ).createShader(body),
    );
    final band = Paint()..color = const Color(0xFFFACC15);
    canvas.drawRect(Rect.fromLTWH(body.left, body.top, cw, 4), band);
    canvas.drawRect(Rect.fromLTWH(body.left, body.bottom - 4, cw, 4), band);
    canvas.drawRect(
      Rect.fromLTWH(body.left + cw * 0.12, body.top, 4, ch),
      band,
    );
    canvas.drawRect(
      Rect.fromLTWH(body.right - cw * 0.12 - 4, body.top, 4, ch),
      band,
    );
    // Parıltı yıldızları
    for (var k = 0; k < 3; k++) {
      final a = (math.sin(_t * 3 + k * 2) + 1) / 2;
      final p = body.topCenter.translate(
        (k - 1) * cw * 0.3,
        -ch * (0.3 + k % 2 * 0.2),
      );
      final sp = Paint()
        ..color = Color.fromRGBO(255, 255, 255, a)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p.translate(-4, 0), p.translate(4, 0), sp);
      canvas.drawLine(p.translate(0, -4), p.translate(0, 4), sp);
    }
  }

  void _mountain(Canvas canvas, Offset c, double w, double h) {
    final base = c.dy + h * 0.02;
    final peak = Offset(c.dx, c.dy - h * 0.62);
    final mountain = Path()
      ..moveTo(c.dx - w * 0.42, base)
      ..lineTo(c.dx - w * 0.2, c.dy - h * 0.3)
      ..lineTo(peak.dx, peak.dy)
      ..lineTo(c.dx + w * 0.22, c.dy - h * 0.32)
      ..lineTo(c.dx + w * 0.42, base)
      ..close();
    canvas.drawPath(
      mountain,
      Paint()
        ..shader =
            const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF94A3B8), Color(0xFF4D7C0F), Color(0xFF15803D)],
              stops: [0.2, 0.6, 1],
            ).createShader(
              Rect.fromLTRB(c.dx - w * 0.42, peak.dy, c.dx + w * 0.42, base),
            ),
    );
    // Gölgeli yan
    canvas.drawPath(
      Path()
        ..moveTo(peak.dx, peak.dy)
        ..lineTo(c.dx + w * 0.22, c.dy - h * 0.32)
        ..lineTo(c.dx + w * 0.42, base)
        ..lineTo(c.dx + w * 0.05, base)
        ..close(),
      Paint()..color = const Color(0x22000000),
    );
    // Karlı zirve
    canvas.drawPath(
      Path()
        ..moveTo(peak.dx, peak.dy)
        ..lineTo(peak.dx - w * 0.09, peak.dy + h * 0.13)
        ..lineTo(peak.dx - w * 0.03, peak.dy + h * 0.1)
        ..lineTo(peak.dx + w * 0.02, peak.dy + h * 0.14)
        ..lineTo(peak.dx + w * 0.09, peak.dy + h * 0.12)
        ..close(),
      Paint()..color = Colors.white,
    );
    // Eteklerde çamlar
    for (final dx in const [-0.34, -0.24, 0.26, 0.35]) {
      _pine(canvas, Offset(c.dx + w * dx, base - 2), h * 0.18);
    }
  }

  void _rainbow(Canvas canvas, Offset c, double r) {
    const cols = [
      Color(0xAAEF4444),
      Color(0xAAF59E0B),
      Color(0xAAFACC15),
      Color(0xAA22C55E),
      Color(0xAA3B82F6),
      Color(0xAAA855F7),
    ];
    for (var k = 0; k < cols.length; k++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r - k * 4),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = cols[k]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }

  void _mushroom(Canvas canvas, Offset base, double size, Color cap) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: base.translate(0, -size * 0.25),
          width: size * 0.32,
          height: size * 0.5,
        ),
        Radius.circular(size * 0.1),
      ),
      Paint()..color = const Color(0xFFFEF3C7),
    );
    final capRect = Rect.fromCenter(
      center: base.translate(0, -size * 0.5),
      width: size,
      height: size * 0.7,
    );
    canvas.drawArc(capRect, math.pi, math.pi, true, Paint()..color = cap);
    final dot = Paint()..color = Colors.white;
    for (final o in const [
      Offset(-0.22, -0.68),
      Offset(0.15, -0.72),
      Offset(0.02, -0.6),
    ]) {
      canvas.drawCircle(
        base.translate(o.dx * size, o.dy * size),
        size * 0.07,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(IslandPainter old) =>
      old.phase != phase || old.glow != glow || old.island != island;
}
