import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/voice_lines.dart';
import '../../../models/lesson_unit_model.dart';
import '../../../shared/widgets/arabic_text.dart';
import '../../../shared/widgets/wooden_button.dart';

/// Harf çizgi filmi: harf yüzü olan bir karaktere dönüşür, zıplayarak
/// sahneye girer, göz kırpar, konuşurken ağzı oynar ve kendini tanıtır.
class LetterCartoon extends ConsumerStatefulWidget {
  const LetterCartoon({super.key, required this.letter, required this.onDone});

  final LetterModel letter;
  final VoidCallback onDone;

  @override
  ConsumerState<LetterCartoon> createState() => _LetterCartoonState();
}

class _LetterCartoonState extends ConsumerState<LetterCartoon>
    with TickerProviderStateMixin {
  late final AudioService _audio = ref.read(audioServiceProvider);

  /// Sahneye zıplayarak giriş.
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  /// Sürekli hafif sallanma, göz kırpma ve ağız hareketi için saat.
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  )..repeat();

  /// Konuşma balonundaki yazının harf harf belirmesi.
  late final AnimationController _type = AnimationController(vsync: this);

  bool _talking = false;
  int _run = 0;

  VoiceLine get _line => VoiceLines.letterCartoon(widget.letter);

  @override
  void initState() {
    super.initState();
    _play();
  }

  Future<void> _play() async {
    final run = ++_run;
    await _audio.stopVoice();
    _type
      ..duration = Duration(milliseconds: 45 * _line.text.length)
      ..value = 0;
    setState(() => _talking = false);
    await _enter.forward(from: 0);
    if (!mounted || run != _run) return;
    setState(() => _talking = true);
    _type.forward(from: 0);
    final started = DateTime.now();
    await _audio.speakGuide(_line.text, key: _line.key);
    // Ses yoksa ya da çok çabuk bittiyse yazı bitene kadar konuşmaya devam.
    final rest = _type.duration! - DateTime.now().difference(started);
    if (rest > Duration.zero) await Future<void>.delayed(rest);
    if (mounted && run == _run) setState(() => _talking = false);
  }

  @override
  void dispose() {
    _run++;
    _enter.dispose();
    _idle.dispose();
    _type.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.letter;
    final color = _letterColor(l);
    return LayoutBuilder(
      builder: (context, box) {
        final stage = math.min(box.maxWidth - 16, box.maxHeight * 0.6);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
          child: Column(
            children: [
              // Konuşma balonu: yazı harf harf belirir.
              AnimatedBuilder(
                animation: _type,
                builder: (_, _) {
                  final n = (_line.text.length * _type.value).ceil();
                  return _SpeechBubble(
                    color: color,
                    text: _line.text,
                    visible: n,
                  );
                },
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: stage,
                height: stage,
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_enter, _idle]),
                    builder: (_, _) => LetterCartoonStage(
                      letter: l,
                      color: color,
                      size: stage,
                      enter: _enter.value,
                      idle: _idle.value,
                      talking: _talking,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  WoodenButton(
                    key: const Key('cartoon_replay'),
                    label: 'Bir daha',
                    icon: Icons.replay_rounded,
                    onPressed: _play,
                  ),
                  WoodenButton.green(
                    key: const Key('cartoon_done'),
                    label: 'Tanıştık!',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () {
                      _run++;
                      _audio.stopVoice();
                      widget.onDone();
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Her harfe kendi canlı rengi.
Color _letterColor(LetterModel l) {
  const palette = [
    Color(0xFFEF4444),
    Color(0xFFF97316),
    Color(0xFF8B5CF6),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFEC4899),
    Color(0xFF6366F1),
    Color(0xFF14B8A6),
  ];
  var h = 0;
  for (final c in l.id.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return palette[h % palette.length];
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({
    required this.color,
    required this.text,
    required this.visible,
  });

  final Color color;
  final String text;
  final int visible;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 19,
      height: 1.3,
      fontWeight: FontWeight.w900,
      color: AppColors.deep(color),
    );
    return CustomPaint(
      painter: _BubbleTail(color: color),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color, width: 4),
          boxShadow: softShadow(const Color(0x33000000)),
        ),
        // Görünmeyen kısım yer tutsun ki balon büyüyüp küçülmesin.
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: text.substring(0, visible.clamp(0, text.length))),
              TextSpan(
                text: text.substring(visible.clamp(0, text.length)),
                style: const TextStyle(color: Colors.transparent),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: style,
        ),
      ),
    );
  }
}

class _BubbleTail extends CustomPainter {
  _BubbleTail({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final top = size.height - 16;
    final path = Path()
      ..moveTo(cx - 16, top)
      ..lineTo(cx, size.height)
      ..lineTo(cx + 16, top)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      Path()
        ..moveTo(cx - 16, top)
        ..lineTo(cx, size.height)
        ..lineTo(cx + 16, top),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BubbleTail old) => old.color != color;
}

/// Yüzün harf gövdesindeki yeri (Alignment) ve büyüklüğü.
const Map<String, (double, double, double)> _face = {
  'elif': (0.0, -0.05, 0.85),
  'be': (0.0, 0.08, 1.0),
  'te': (0.0, 0.42, 0.95),
  'se': (0.0, 0.45, 0.95),
  'cim': (0.0, -0.22, 0.9),
  'ha': (0.0, -0.22, 0.9),
  'hi': (0.0, -0.08, 0.9),
  'dal': (0.05, 0.05, 0.9),
  'zel': (0.05, 0.38, 0.85),
  'ra': (0.1, -0.05, 0.8),
  'ze': (0.12, 0.3, 0.8),
  'sin': (0.1, 0.05, 1.0),
  'sin2': (0.1, 0.42, 0.95),
  'sad': (0.2, 0.05, 0.95),
  'dad': (0.2, 0.35, 0.9),
  'ti': (0.05, 0.4, 0.95),
  'zi': (0.15, 0.4, 0.95),
  'ayn': (0.0, -0.2, 0.9),
  'gayn': (0.0, 0.12, 0.85),
  'fe': (0.0, 0.42, 0.95),
  'kaf': (0.0, 0.42, 0.95),
  'kef': (0.0, 0.4, 0.85),
  'lam': (0.0, 0.3, 0.9),
  'mim': (0.0, -0.12, 0.8),
  'nun': (0.0, 0.42, 0.95),
  'vav': (0.05, -0.1, 0.8),
  'he': (0.0, 0.0, 0.85),
  'lamelif': (0.0, 0.4, 0.8),
  'hemze': (0.0, 0.0, 0.9),
  'ye': (0.12, -0.05, 0.95),
};

/// Sahne (testte bütün harfleri yan yana görmek için de kullanılır).
class LetterCartoonStage extends StatelessWidget {
  const LetterCartoonStage({
    super.key,
    required this.letter,
    this.color,
    required this.size,
    required this.enter,
    required this.idle,
    required this.talking,
  });

  final LetterModel letter;
  final Color? color;
  final double size;
  final double enter;
  final double idle;
  final bool talking;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? _letterColor(letter);
    // Giriş: sağdan üç sekişle gelir.
    final e = Curves.easeOut.transform(enter);
    final dx = (1 - e) * size * 0.9;
    final hops = (math.sin(enter * math.pi * 3)).abs() * (1 - enter);
    final dy = -hops * size * 0.22;
    // Yere değince yayvanlaşır.
    final land = 1 - (math.sin(enter * math.pi * 3)).abs();
    final squash = enter < 1 ? 1 + land * 0.12 * (1 - enter) : 1.0;
    // Sonra sallanır, konuşurken zıplar.
    final w = math.sin(idle * math.pi * 2);
    final tilt = w * (talking ? 0.07 : 0.04);
    final bob = talking ? -(math.sin(idle * math.pi * 8)).abs() * 8 : w * 3;
    final face = _face[letter.id] ?? (0.0, 0.0, 1.0);
    final glyphSize = size * (letter.id == 'lamelif' ? 0.6 : 0.64);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Güneşli arka plan
        Positioned.fill(
          child: CustomPaint(
            painter: _Backdrop(color: color, t: idle),
          ),
        ),
        // Gölge
        Align(
          alignment: const Alignment(0, 0.92),
          child: Transform.translate(
            offset: Offset(dx, 0),
            child: Container(
              width: size * 0.45 * (1 - hops * 0.4),
              height: size * 0.06,
              decoration: BoxDecoration(
                color: const Color(0x33000000),
                borderRadius: BorderRadius.circular(size),
              ),
            ),
          ),
        ),
        Center(
          child: Transform.translate(
            offset: Offset(dx, dy + bob - size * 0.07),
            child: Transform.rotate(
              angle: tilt + (1 - e) * 0.4,
              child: Transform.scale(
                scaleX: squash,
                scaleY: 2 - squash,
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: size * 0.9,
                  height: size * 0.9,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Harf gövdesi: beyaz kontur + renkli dolgu
                      ArabicText(
                        letter.arabic,
                        fontSize: glyphSize,
                        height: 1.0,
                        color: color,
                        fontWeight: FontWeight.w700,
                        shadows: const [
                          Shadow(
                            color: Colors.white,
                            blurRadius: 0,
                            offset: Offset(3, 3),
                          ),
                          Shadow(
                            color: Colors.white,
                            blurRadius: 0,
                            offset: Offset(-3, -3),
                          ),
                          Shadow(
                            color: Colors.white,
                            blurRadius: 0,
                            offset: Offset(3, -3),
                          ),
                          Shadow(
                            color: Colors.white,
                            blurRadius: 0,
                            offset: Offset(-3, 3),
                          ),
                          Shadow(
                            color: Color(0x55000000),
                            blurRadius: 8,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      Align(
                        alignment: Alignment(face.$1, face.$2),
                        child: LetterFace(
                          size: size * 0.3 * face.$3,
                          idle: idle,
                          talking: talking,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Harf karakterinin yüzü (gözler, yanaklar, ağız).
class LetterFace extends StatelessWidget {
  const LetterFace({
    super.key,
    required this.size,
    required this.idle,
    required this.talking,
  });
  final double size;
  final double idle;
  final bool talking;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(size, size * 0.75),
    painter: _FacePainter(idle: idle, talking: talking),
  );
}

class _FacePainter extends CustomPainter {
  _FacePainter({required this.idle, required this.talking});
  final double idle;
  final bool talking;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final eyeR = w * 0.17;
    final eyeY = s.height * 0.32;
    // Göz kırpma: her döngüde kısa bir an.
    final blinkT = (idle * 3) % 1;
    final blink = blinkT > 0.93 ? 0.12 : 1.0;
    // Gözbebekleri yavaşça etrafa bakar.
    final look = Offset(
      math.sin(idle * math.pi * 2) * eyeR * 0.3,
      math.cos(idle * math.pi * 4) * eyeR * 0.15,
    );
    final outline = Paint()
      ..color = const Color(0xFF1F2937)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035;
    for (final ex in [w * 0.3, w * 0.7]) {
      final c = Offset(ex, eyeY);
      final r = Rect.fromCenter(
        center: c,
        width: eyeR * 2,
        height: eyeR * 2.3 * blink,
      );
      canvas.drawOval(r, Paint()..color = Colors.white);
      canvas.drawOval(r, outline);
      if (blink > 0.5) {
        canvas.drawCircle(
          c + look,
          eyeR * 0.55,
          Paint()..color = const Color(0xFF1F2937),
        );
        canvas.drawCircle(
          c + look + Offset(-eyeR * 0.2, -eyeR * 0.22),
          eyeR * 0.18,
          Paint()..color = Colors.white,
        );
      }
    }
    // Yanaklar
    final cheek = Paint()..color = const Color(0x88FB7185);
    for (final cx in [w * 0.1, w * 0.9]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, s.height * 0.62),
          width: w * 0.16,
          height: w * 0.1,
        ),
        cheek,
      );
    }
    // Ağız: konuşurken açılıp kapanır, yoksa gülümser.
    final mouthC = Offset(w * 0.5, s.height * 0.68);
    if (talking) {
      final open = 0.25 + (math.sin(idle * math.pi * 26)).abs() * 0.75;
      final r = Rect.fromCenter(
        center: mouthC,
        width: w * 0.26,
        height: w * 0.2 * open,
      );
      canvas.drawOval(r, Paint()..color = const Color(0xFF7F1D1D));
      canvas.drawOval(r, outline);
    } else {
      final smile = Path()
        ..moveTo(mouthC.dx - w * 0.16, mouthC.dy - w * 0.04)
        ..quadraticBezierTo(
          mouthC.dx,
          mouthC.dy + w * 0.14,
          mouthC.dx + w * 0.16,
          mouthC.dy - w * 0.04,
        );
      canvas.drawPath(smile, outline..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.idle != idle || old.talking != talking;
}

class _Backdrop extends CustomPainter {
  _Backdrop({required this.color, required this.t});
  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final r = s.shortestSide / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.lerp(Colors.white, color, 0.12)!,
            Color.lerp(Colors.white, color, 0.35)!,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // Dönen ışınlar
    final ray = Paint()..color = Colors.white.withValues(alpha: 0.35);
    for (var i = 0; i < 12; i++) {
      final a = t * math.pi * 2 / 3 + i * math.pi / 6;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a - 0.1) * r, c.dy + math.sin(a - 0.1) * r)
        ..lineTo(c.dx + math.cos(a + 0.1) * r, c.dy + math.sin(a + 0.1) * r)
        ..close();
      canvas.drawPath(path, ray);
    }
    // Parıldayan yıldızlar
    final star = Paint()..color = const Color(0xFFFBBF24);
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 + 0.4;
      final p = c + Offset(math.cos(a), math.sin(a)) * r * 0.86;
      final tw = 0.5 + 0.5 * math.sin(t * math.pi * 6 + i);
      canvas.drawCircle(p, 3 + 4 * tw, star);
    }
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
  }

  @override
  bool shouldRepaint(_Backdrop old) => old.t != t || old.color != color;
}
