import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/asset_registry.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_progress_model.dart';
import 'guide_characters.dart';

enum MascotMood { idle, talking, happy, oops }

/// Ekranda sürekli eşlik eden Bilge Baykuş.
///
/// * İlk görünüşte [message] yönergesini seslendirir.
/// * Dokununca yönergeyi tekrar okur ve zıplar.
/// * [mood] değişince sevinç / "hoppala" animasyonu yapar.
/// * assets/animations/owl.json varsa Lottie, yoksa CustomPainter baykuş çizilir.
class MascotGuide extends ConsumerStatefulWidget {
  const MascotGuide({
    super.key,
    required this.message,
    this.audioKey,
    this.fallbackAudioKey,
    this.autoSpeak = true,
    this.mood = MascotMood.idle,
    this.size = 92,
    this.showBubble = true,
    this.onSpoken,
  });

  final String message;
  final String? audioKey;

  /// Adsız yedek kayıt (bkz. [AudioService.speakGuide]).
  final String? fallbackAudioKey;
  final bool autoSpeak;
  final MascotMood mood;
  final double size;
  final bool showBubble;
  final VoidCallback? onSpoken;

  @override
  ConsumerState<MascotGuide> createState() => _MascotGuideState();
}

class _MascotGuideState extends ConsumerState<MascotGuide>
    with TickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();
  late final AnimationController _jump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  bool _talking = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoSpeak) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _speak());
    }
  }

  @override
  void didUpdateWidget(MascotGuide old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood &&
        (widget.mood == MascotMood.happy || widget.mood == MascotMood.oops)) {
      _jump.forward(from: 0);
    }
    if (old.message != widget.message && widget.autoSpeak) {
      _speak();
    }
  }

  Future<void> _speak() async {
    if (!mounted) return;
    setState(() => _talking = true);
    _jump.forward(from: 0);
    await ref
        .read(audioServiceProvider)
        .speakGuide(
          widget.message,
          key: widget.audioKey,
          fallbackKey: widget.fallbackAudioKey,
        );
    if (!mounted) return;
    setState(() => _talking = false);
    widget.onSpoken?.call();
  }

  @override
  void dispose() {
    _idle.dispose();
    _jump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minimal = ref.watch(
      progressProvider.select((p) => p.ageMode.minimalText),
    );
    final mood = _talking ? MascotMood.talking : widget.mood;
    final guide = ref.watch(progressProvider.select((p) => p.guide));
    final guideName = ref.watch(progressProvider.select((p) => p.guideName()));

    // Kendi katmanında: baykuş her karede kıpırdarken ekranın geri kalanı
    // yeniden çizilmez.
    final owl = RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_idle, _jump]),
        builder: (context, _) {
          final jumpT = Curves.easeOut.transform(
            math.sin(_jump.value * math.pi).clamp(0.0, 1.0),
          );
          final bob = math.sin(_idle.value * 2 * math.pi) * 3;
          final tilt = widget.mood == MascotMood.oops
              ? math.sin(_jump.value * math.pi * 4) * 0.12
              : 0.0;
          return Transform.translate(
            offset: Offset(0, bob - jumpT * 18),
            child: Transform.rotate(
              angle: tilt,
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: _GuideVisual(
                  guide: guide,
                  mood: mood,
                  phase: _idle.value,
                  flap: jumpT,
                ),
              ),
            ),
          );
        },
      ),
    );

    return Semantics(
      button: true,
      label: '$guideName: ${widget.message}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _speak,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            owl,
            if (widget.showBubble)
              Flexible(
                child: _SpeechBubble(
                  text: minimal ? null : widget.message,
                  talking: _talking,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.text, required this.talking});
  final String? text;
  final bool talking;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6, bottom: 36),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
          bottomLeft: Radius.circular(4),
        ),
        border: Border.all(color: AppColors.woodLight, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: text == null
          // Minik kaşif modu: metin yok, sadece ses simgesi.
          ? Icon(
              talking ? Icons.volume_up_rounded : Icons.replay_rounded,
              color: AppColors.oceanDeep,
              size: 30,
            )
          : Text(
              text!,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
    );
  }
}

/// Seçilen rehberi çizer. Baykuş için Lottie dosyası varsa onu kullanır.
class _GuideVisual extends StatelessWidget {
  const _GuideVisual({
    required this.guide,
    required this.mood,
    required this.phase,
    required this.flap,
  });

  static const _lottiePath = 'assets/animations/owl.json';

  final GuideCharacter guide;
  final MascotMood mood;
  final double phase;
  final double flap;

  @override
  Widget build(BuildContext context) {
    final painter = CustomPaint(
      painter: guidePainter(guide, mood: mood, phase: phase, flap: flap),
    );
    if (guide != GuideCharacter.owl || !AssetRegistry.has(_lottiePath)) {
      return painter;
    }
    return Lottie.asset(
      _lottiePath,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => painter,
    );
  }
}

/// Bilge Baykuş çizimi (asset gerektirmeyen yedek animasyon).
class OwlPainter extends CustomPainter {
  OwlPainter({this.mood = MascotMood.idle, this.phase = 0, this.flap = 0});

  final MascotMood mood;
  final double phase;
  final double flap;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h * 0.58);

    final brown = Paint()..color = const Color(0xFF8B5A2B);
    final darkBrown = Paint()..color = const Color(0xFF6B4423);
    final cream = Paint()..color = const Color(0xFFFDE8C8);

    // Gölge
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.97),
        width: w * 0.6,
        height: h * 0.07,
      ),
      Paint()..color = const Color(0x33000000),
    );

    // Kanatlar
    final wingLift = flap * 0.7 + (mood == MascotMood.happy ? 0.4 : 0);
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(c.dx + side * w * 0.30, c.dy - h * 0.05);
      canvas.rotate(side * (0.25 + wingLift));
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(side * w * 0.04, h * 0.12),
          width: w * 0.2,
          height: h * 0.36,
        ),
        darkBrown,
      );
      canvas.restore();
    }

    // Gövde
    canvas.drawOval(
      Rect.fromCenter(center: c, width: w * 0.66, height: h * 0.74),
      brown,
    );
    // Karın
    canvas.drawOval(
      Rect.fromCenter(
        center: c.translate(0, h * 0.1),
        width: w * 0.42,
        height: h * 0.46,
      ),
      cream,
    );
    // Karın tüyleri
    final feather = Paint()
      ..color = const Color(0xFFE0B98A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.015
      ..strokeCap = StrokeCap.round;
    for (var r = 0; r < 3; r++) {
      for (var i = -1; i <= 1; i++) {
        final p = c.translate(
          i * w * 0.08 + (r.isOdd ? w * 0.04 : 0),
          h * (0.04 + r * 0.09),
        );
        canvas.drawArc(
          Rect.fromCenter(center: p, width: w * 0.07, height: h * 0.05),
          0.3,
          2.5,
          false,
          feather,
        );
      }
    }

    // Kulak tüyleri
    for (final side in [-1.0, 1.0]) {
      final path = Path()
        ..moveTo(c.dx + side * w * 0.14, c.dy - h * 0.30)
        ..lineTo(c.dx + side * w * 0.30, c.dy - h * 0.44)
        ..lineTo(c.dx + side * w * 0.27, c.dy - h * 0.24)
        ..close();
      canvas.drawPath(path, darkBrown);
    }

    // Gözler
    final blink = (phase > 0.92 && phase < 0.97) ? 0.15 : 1.0;
    final happy = mood == MascotMood.happy;
    for (final side in [-1.0, 1.0]) {
      final eye = c.translate(side * w * 0.13, -h * 0.17);
      canvas.drawCircle(
        eye,
        w * 0.12,
        Paint()..color = const Color(0xFFFFF7E6),
      );
      canvas.drawCircle(
        eye,
        w * 0.12,
        Paint()
          ..color = const Color(0xFFF59E0B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.02,
      );
      if (happy) {
        // Gülen gözler: ters yay
        canvas.drawArc(
          Rect.fromCenter(
            center: eye.translate(0, w * 0.02),
            width: w * 0.12,
            height: w * 0.1,
          ),
          math.pi,
          math.pi,
          false,
          Paint()
            ..color = const Color(0xFF1F2937)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.025
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.save();
        canvas.translate(eye.dx, eye.dy);
        canvas.scale(1, blink);
        canvas.drawCircle(
          Offset.zero,
          w * 0.06,
          Paint()..color = const Color(0xFF1F2937),
        );
        canvas.drawCircle(
          Offset(-w * 0.02, -w * 0.02),
          w * 0.02,
          Paint()..color = Colors.white,
        );
        canvas.restore();
      }
    }

    // Gaga (konuşurken açılıp kapanır)
    final talkOpen = mood == MascotMood.talking
        ? (math.sin(phase * math.pi * 16).abs() * h * 0.03)
        : 0.0;
    final beakTop = c.translate(0, -h * 0.10);
    final beak = Path()
      ..moveTo(beakTop.dx - w * 0.05, beakTop.dy)
      ..lineTo(beakTop.dx + w * 0.05, beakTop.dy)
      ..lineTo(beakTop.dx, beakTop.dy + h * 0.08)
      ..close();
    canvas.drawPath(beak, Paint()..color = const Color(0xFFF59E0B));
    if (talkOpen > 0) {
      canvas.drawOval(
        Rect.fromCenter(
          center: beakTop.translate(0, h * 0.06 + talkOpen / 2),
          width: w * 0.06,
          height: talkOpen,
        ),
        Paint()..color = const Color(0xFF7C2D12),
      );
    }

    // Ayaklar
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(c.dx + side * w * 0.1, h * 0.94),
          width: w * 0.12,
          height: h * 0.05,
        ),
        Paint()..color = const Color(0xFFF59E0B),
      );
    }

    // Bilgelik kepi
    final capC = c.translate(0, -h * 0.38);
    final cap = Path()
      ..moveTo(capC.dx - w * 0.26, capC.dy)
      ..lineTo(capC.dx, capC.dy - h * 0.08)
      ..lineTo(capC.dx + w * 0.26, capC.dy)
      ..lineTo(capC.dx, capC.dy + h * 0.07)
      ..close();
    canvas.drawRect(
      Rect.fromCenter(
        center: capC.translate(0, h * 0.05),
        width: w * 0.24,
        height: h * 0.07,
      ),
      Paint()..color = const Color(0xFF1E3A8A),
    );
    canvas.drawPath(cap, Paint()..color = const Color(0xFF1E40AF));
    final tasselSwing = math.sin(phase * 2 * math.pi) * w * 0.02;
    canvas.drawLine(
      capC,
      capC.translate(w * 0.2 + tasselSwing, h * 0.1),
      Paint()
        ..color = AppColors.goldLight
        ..strokeWidth = w * 0.02,
    );
    canvas.drawCircle(
      capC.translate(w * 0.2 + tasselSwing, h * 0.12),
      w * 0.025,
      Paint()..color = AppColors.gold,
    );
  }

  @override
  bool shouldRepaint(OwlPainter old) =>
      old.mood != mood || old.phase != phase || old.flap != flap;
}
