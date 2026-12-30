import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/lesson_unit_model.dart';

/// Harf çiziminin saf (UI'dan bağımsız, test edilebilir) mantığı.
///
/// Harf iskeleti Catmull-Rom eğrisiyle yumuşatılır, eşit aralıklı kontrol
/// noktalarına (waypoint) bölünür. Parmak bir noktaya [tolerance] kadar
/// yaklaşınca o nokta "değildi" sayılır; değilen oran [threshold]'a
/// ulaşınca çizim tamamlanır.
class TracingModel {
  TracingModel({
    required List<List<Offset>> strokes,
    required this.threshold,
    required this.tolerance,
    double spacing = 0.045,
  }) : paths = [for (final s in strokes) smooth(s)] {
    for (var si = 0; si < paths.length; si++) {
      for (final p in resample(paths[si], spacing)) {
        waypoints.add(Waypoint(p, si));
      }
    }
  }

  /// Yumuşatılmış iskeletler (0..1 koordinatlarında).
  final List<List<Offset>> paths;
  final List<Waypoint> waypoints = [];
  final double threshold;
  final double tolerance;

  int get visitedCount => waypoints.where((w) => w.visited).length;
  double get progress =>
      waypoints.isEmpty ? 1 : visitedCount / waypoints.length;
  bool get isComplete => progress >= threshold;

  /// Normalize edilmiş bir dokunma noktası. Yeni nokta değildiyse true döner.
  bool touch(Offset p) {
    var changed = false;
    for (final w in waypoints) {
      if (!w.visited && (w.position - p).distance <= tolerance) {
        w.visited = true;
        changed = true;
      }
    }
    return changed;
  }

  /// Hızlı hareketlerde aradaki noktaları da say.
  bool touchSegment(Offset from, Offset to) {
    final dist = (to - from).distance;
    final steps = math.max(1, (dist / (tolerance / 2)).ceil());
    var changed = false;
    for (var i = 1; i <= steps; i++) {
      changed = touch(Offset.lerp(from, to, i / steps)!) || changed;
    }
    return changed;
  }

  void reset() {
    for (final w in waypoints) {
      w.visited = false;
    }
  }

  /// Catmull-Rom ile yumuşatma.
  static List<Offset> smooth(List<Offset> pts, {int samples = 10}) {
    if (pts.length < 3) return List.of(pts);
    final out = <Offset>[];
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[math.max(0, i - 1)];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = pts[math.min(pts.length - 1, i + 2)];
      for (var s = 0; s < samples; s++) {
        final t = s / samples;
        final t2 = t * t;
        final t3 = t2 * t;
        out.add(
          Offset(
            0.5 *
                (2 * p1.dx +
                    (-p0.dx + p2.dx) * t +
                    (2 * p0.dx - 5 * p1.dx + 4 * p2.dx - p3.dx) * t2 +
                    (-p0.dx + 3 * p1.dx - 3 * p2.dx + p3.dx) * t3),
            0.5 *
                (2 * p1.dy +
                    (-p0.dy + p2.dy) * t +
                    (2 * p0.dy - 5 * p1.dy + 4 * p2.dy - p3.dy) * t2 +
                    (-p0.dy + 3 * p1.dy - 3 * p2.dy + p3.dy) * t3),
          ),
        );
      }
    }
    out.add(pts.last);
    return out;
  }

  /// Yolu eşit yay uzunluklu noktalara böler (uçlar dahil).
  static List<Offset> resample(List<Offset> path, double spacing) {
    if (path.length < 2) return List.of(path);
    final out = <Offset>[path.first];
    var carry = 0.0;
    for (var i = 1; i < path.length; i++) {
      var a = path[i - 1];
      final b = path[i];
      var seg = (b - a).distance;
      while (carry + seg >= spacing) {
        final t = (spacing - carry) / seg;
        a = Offset.lerp(a, b, t)!;
        out.add(a);
        seg = (b - a).distance;
        carry = 0;
      }
      carry += seg;
    }
    if ((out.last - path.last).distance > spacing * 0.4) out.add(path.last);
    return out;
  }
}

class Waypoint {
  Waypoint(this.position, this.stroke);
  final Offset position;
  final int stroke;
  bool visited = false;
}

/// Parmakla harf çizme tuvali.
class LetterTracingCanvas extends StatefulWidget {
  const LetterTracingCanvas({
    super.key,
    required this.letter,
    required this.threshold,
    required this.tolerance,
    required this.onComplete,
    this.onProgress,
  });

  final LetterModel letter;
  final double threshold;
  final double tolerance;
  final VoidCallback onComplete;
  final ValueChanged<double>? onProgress;

  @override
  State<LetterTracingCanvas> createState() => LetterTracingCanvasState();
}

class LetterTracingCanvasState extends State<LetterTracingCanvas>
    with TickerProviderStateMixin {
  late TracingModel _model;
  final List<List<Offset>> _ink = [];
  Offset? _last;
  bool _done = false;

  late final AnimationController _arrows = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void didUpdateWidget(LetterTracingCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.letter.id != widget.letter.id ||
        oldWidget.threshold != widget.threshold ||
        oldWidget.tolerance != widget.tolerance) {
      _build();
      clear();
    }
  }

  void _build() {
    _model = TracingModel(
      strokes: widget.letter.strokes,
      threshold: widget.threshold,
      tolerance: widget.tolerance,
    );
  }

  void clear() {
    setState(() {
      _model.reset();
      _ink.clear();
      _done = false;
      _shine.reset();
    });
    widget.onProgress?.call(0);
  }

  @override
  void dispose() {
    _arrows.dispose();
    _shine.dispose();
    super.dispose();
  }

  void _handle(Offset local, double side, {bool start = false}) {
    if (_done) return;
    final p = Offset(local.dx / side, local.dy / side);
    setState(() {
      if (start || _ink.isEmpty) {
        _ink.add([p]);
        _model.touch(p);
      } else {
        _ink.last.add(p);
        if (_last != null) _model.touchSegment(_last!, p);
      }
      _last = p;
    });
    widget.onProgress?.call(_model.progress);
    if (_model.isComplete) {
      _done = true;
      _shine.forward(from: 0);
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final side = math.min(box.maxWidth, box.maxHeight);
        return Center(
          child: SizedBox.square(
            dimension: side,
            child: GestureDetector(
              onPanStart: (d) => _handle(d.localPosition, side, start: true),
              onPanUpdate: (d) => _handle(d.localPosition, side),
              onPanEnd: (_) => _last = null,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: AppRadii.cardRadius,
                  border: Border.all(color: AppColors.woodLight, width: 5),
                  boxShadow: softShadow(const Color(0x44000000)),
                ),
                child: ClipRRect(
                  borderRadius: AppRadii.cardRadius,
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_arrows, _shine]),
                      builder: (_, _) => CustomPaint(
                        painter: TracingPainter(
                          model: _model,
                          ink: _ink,
                          dots: widget.letter.dots,
                          arrowPhase: _arrows.value,
                          shine: _shine.value,
                          done: _done,
                          tolerance: widget.tolerance,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class TracingPainter extends CustomPainter {
  TracingPainter({
    required this.model,
    required this.ink,
    required this.dots,
    required this.arrowPhase,
    required this.shine,
    required this.done,
    required this.tolerance,
  });

  final TracingModel model;
  final List<List<Offset>> ink;
  final List<Offset> dots;
  final double arrowPhase;
  final double shine;
  final bool done;
  final double tolerance;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    Offset px(Offset p) => Offset(p.dx * s, p.dy * s);

    // Kılavuz zemin çizgileri (satır çizgisi)
    final rule = Paint()
      ..color = const Color(0xFFE0F2FE)
      ..strokeWidth = 2;
    for (final y in [0.25, 0.5, 0.75]) {
      canvas.drawLine(Offset(0, y * s), Offset(s, y * s), rule);
    }

    // Harfin kılavuz yolu: geniş, yumuşak şerit
    final guideWidth = tolerance * s * 1.6;
    for (final path in model.paths) {
      final p = _toPath(path, px);
      canvas.drawPath(
        p,
        Paint()
          ..color = done
              ? AppColors.goldLight.withValues(alpha: 0.5)
              : const Color(0xFFFDE68A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = guideWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      // Kesik orta çizgi
      _dashed(canvas, path, px, s);
    }

    // Kontrol noktaları
    for (final w in model.waypoints) {
      canvas.drawCircle(
        px(w.position),
        s * 0.012,
        Paint()
          ..color = w.visited ? AppColors.success : const Color(0xFFCBD5E1),
      );
    }

    // Yön okları (sağdan sola akan)
    if (!done) {
      for (final path in model.paths) {
        _arrowsAlong(canvas, path, px, s);
      }
    }

    // Başlangıç noktaları
    for (var i = 0; i < model.paths.length; i++) {
      final start = px(model.paths[i].first);
      canvas.drawCircle(start, s * 0.035, Paint()..color = AppColors.success);
      final tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: Colors.white,
            fontSize: s * 0.04,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, start - Offset(tp.width / 2, tp.height / 2));
    }

    // Noktalar (harfin noktaları)
    for (final d in dots) {
      canvas.drawCircle(
        px(d),
        s * 0.035,
        Paint()..color = AppColors.ink.withValues(alpha: 0.75),
      );
    }

    // Çocuğun mürekkebi
    final inkPaint = Paint()
      ..color = done ? AppColors.gold : AppColors.oceanDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final stroke in ink) {
      if (stroke.length == 1) {
        canvas.drawCircle(
          px(stroke.first),
          s * 0.022,
          Paint()..color = inkPaint.color,
        );
      } else {
        canvas.drawPath(_toPath(stroke, px), inkPaint);
      }
    }

    // Tamamlanınca altın ışıltı
    if (done) {
      final glow = Paint()
        ..color = AppColors.goldLight.withValues(alpha: 0.7 * (1 - shine * 0.5))
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.06 + shine * s * 0.03
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      for (final path in model.paths) {
        canvas.drawPath(_toPath(path, px), glow);
      }
      final sparkle = Paint()..color = Colors.white;
      for (var i = 0; i < model.waypoints.length; i += 3) {
        final r = s * 0.012 * (1 + math.sin((shine + i * 0.15) * math.pi * 2));
        canvas.drawCircle(px(model.waypoints[i].position), r.abs(), sparkle);
      }
    }
  }

  Path _toPath(List<Offset> pts, Offset Function(Offset) px) {
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final p = px(pts[i]);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path;
  }

  void _dashed(
    Canvas canvas,
    List<Offset> pts,
    Offset Function(Offset) px,
    double s,
  ) {
    final paint = Paint()
      ..color = const Color(0xFFD97706)
      ..strokeWidth = s * 0.008
      ..strokeCap = StrokeCap.round;
    final resampled = TracingModel.resample(pts, 0.02);
    for (var i = 0; i + 1 < resampled.length; i += 2) {
      canvas.drawLine(px(resampled[i]), px(resampled[i + 1]), paint);
    }
  }

  void _arrowsAlong(
    Canvas canvas,
    List<Offset> pts,
    Offset Function(Offset) px,
    double s,
  ) {
    final samples = TracingModel.resample(pts, 0.012);
    if (samples.length < 3) return;
    final paint = Paint()
      ..color = AppColors.woodLight
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.012
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const count = 3;
    for (var k = 0; k < count; k++) {
      final t = ((arrowPhase + k / count) % 1.0);
      final i = (t * (samples.length - 2)).floor().clamp(1, samples.length - 2);
      final a = px(samples[i - 1]);
      final b = px(samples[i + 1]);
      final dir = b - a;
      if (dir.distance == 0) continue;
      final u = dir / dir.distance;
      final n = Offset(-u.dy, u.dx);
      final tip = px(samples[i]) + u * s * 0.02;
      final len = s * 0.035;
      final path = Path()
        ..moveTo(
          (tip - u * len + n * len * 0.7).dx,
          (tip - u * len + n * len * 0.7).dy,
        )
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(
          (tip - u * len - n * len * 0.7).dx,
          (tip - u * len - n * len * 0.7).dy,
        );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(TracingPainter old) => true;
}
