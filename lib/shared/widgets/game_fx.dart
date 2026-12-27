import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Oyunlara canlılık katan efektler: renkli parçacık patlamaları ve uçuşan
/// övgü yazıları ("Harika!", "Maşallah!"). Tek bir katmanda çizilir; efekt
/// yokken hiç kare çizmez.
class GameFx extends ChangeNotifier {
  final _layerKey = GlobalKey();
  final _rnd = math.Random();
  final List<_Particle> _particles = [];
  final List<_Praise> _praises = [];

  static const _words = [
    'Harika!',
    'Süper!',
    'Maşallah!',
    'Aferin!',
    'Bravo!',
    'Müthiş!',
    'Çok güzel!',
  ];

  static const _palette = [
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFFFACC15),
    Color(0xFF22C55E),
    Color(0xFF3B82F6),
    Color(0xFFA855F7),
    Color(0xFFEC4899),
  ];

  bool get active => _particles.isNotEmpty || _praises.isNotEmpty;

  Offset? _toLocal(Offset global) {
    final box = _layerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.globalToLocal(global);
  }

  Size get _size {
    final box = _layerKey.currentContext?.findRenderObject() as RenderBox?;
    return box != null && box.hasSize ? box.size : const Size(400, 600);
  }

  /// Ekran koordinatındaki bir noktada parçacık patlaması.
  void burstAt(Offset global, {int count = 18}) {
    final p = _toLocal(global);
    if (p != null) _burst(p, count);
  }

  void _burst(Offset p, int count) {
    for (var i = 0; i < count; i++) {
      final a = _rnd.nextDouble() * math.pi * 2;
      final speed = 120 + _rnd.nextDouble() * 220;
      _particles.add(
        _Particle(
          pos: p,
          vel: Offset(math.cos(a), math.sin(a)) * speed - const Offset(0, 80),
          color: _palette[_rnd.nextInt(_palette.length)],
          size: 4 + _rnd.nextDouble() * 5,
          star: _rnd.nextDouble() < 0.35,
        ),
      );
    }
    notifyListeners();
  }

  /// Doğru cevap kutlaması: patlama + övgü. [global] verilmezse ekranın üst
  /// ortasında.
  void celebrate({Offset? global, int streak = 0}) {
    final size = _size;
    final p =
        (global == null ? null : _toLocal(global)) ??
        Offset(size.width / 2, size.height * 0.3);
    _burst(p, streak >= 3 ? 30 : 18);
    // Her doğruda değil, arada bir övgü: daha anlamlı ve daha az kalabalık.
    if (streak >= 2 || _rnd.nextDouble() < 0.45) {
      final word = streak >= 3
          ? '$streak seri! 🔥'
          : _words[_rnd.nextInt(_words.length)];
      _praises.add(
        _Praise(
          text: word,
          pos: Offset(
            (p.dx).clamp(80.0, size.width - 80),
            (p.dy - 30).clamp(40.0, size.height - 40),
          ),
          color: _palette[_rnd.nextInt(_palette.length)],
        ),
      );
    }
    notifyListeners();
  }

  void _step(double dt) {
    for (final p in _particles) {
      p.t += dt;
      p.vel += Offset(0, 520 * dt);
      p.pos += p.vel * dt;
    }
    _particles.removeWhere((p) => p.t > 0.9);
    for (final w in _praises) {
      w.t += dt;
    }
    _praises.removeWhere((w) => w.t > 1.1);
  }
}

class _Particle {
  _Particle({
    required this.pos,
    required this.vel,
    required this.color,
    required this.size,
    required this.star,
  });
  Offset pos;
  Offset vel;
  final Color color;
  final double size;
  final bool star;
  double t = 0;
}

class _Praise {
  _Praise({required this.text, required this.pos, required this.color});
  final String text;
  final Offset pos;
  final Color color;
  double t = 0;
  TextPainter? painter;
}

/// [GameFx] efektlerini [child]ın üstünde çizen katman.
class GameFxLayer extends StatefulWidget {
  const GameFxLayer({super.key, required this.fx, required this.child});

  final GameFx fx;
  final Widget child;

  @override
  State<GameFxLayer> createState() => _GameFxLayerState();
}

class _GameFxLayerState extends State<GameFxLayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _repaint = ValueNotifier<int>(0);
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    widget.fx.addListener(_wake);
  }

  @override
  void dispose() {
    widget.fx.removeListener(_wake);
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  void _wake() {
    if (!_ticker.isActive && widget.fx.active) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    widget.fx._step(dt);
    _repaint.value++;
    if (!widget.fx.active) _ticker.stop();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: widget.fx._layerKey,
      children: [
        Positioned.fill(child: widget.child),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _FxPainter(widget.fx, _repaint)),
            ),
          ),
        ),
      ],
    );
  }
}

class _FxPainter extends CustomPainter {
  _FxPainter(this.fx, Listenable repaint) : super(repaint: repaint);
  final GameFx fx;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in fx._particles) {
      final a = (1 - p.t / 0.9).clamp(0.0, 1.0);
      final paint = Paint()..color = p.color.withValues(alpha: a);
      if (p.star) {
        _star(canvas, p.pos, p.size * 1.4, p.t * 6, paint);
      } else {
        canvas.drawCircle(p.pos, p.size, paint);
      }
    }
    for (final w in fx._praises) {
      final tp = w.painter ??= TextPainter(
        text: TextSpan(
          text: w.text,
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w900,
            color: w.color,
            shadows: const [
              Shadow(color: Colors.white, blurRadius: 0, offset: Offset(2, 2)),
              Shadow(color: Color(0x88000000), blurRadius: 6),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      // Hızla büyü, yukarı süzül, sön.
      final grow = Curves.elasticOut.transform((w.t / 0.5).clamp(0.0, 1.0));
      final fade = w.t < 0.8 ? 1.0 : (1 - (w.t - 0.8) / 0.3).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(w.pos.dx, w.pos.dy - w.t * 40);
      canvas.scale(0.4 + 0.6 * grow);
      canvas.translate(-tp.width / 2, -tp.height / 2);
      if (fade < 1) {
        canvas.saveLayer(
          Rect.fromLTWH(-10, -10, tp.width + 20, tp.height + 20),
          Paint()..color = Color.fromRGBO(0, 0, 0, fade),
        );
        tp.paint(canvas, Offset.zero);
        canvas.restore();
      } else {
        tp.paint(canvas, Offset.zero);
      }
      canvas.restore();
    }
  }

  void _star(Canvas canvas, Offset c, double r, double rot, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = rot + i * math.pi / 5;
      final rr = i.isEven ? r : r * 0.45;
      final p = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  @override
  bool shouldRepaint(_FxPainter old) => false;
}
