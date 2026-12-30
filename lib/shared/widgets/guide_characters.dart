import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/user_progress_model.dart';
import 'mascot_guide_widget.dart';

/// Seçilen rehber karakterin ressamı.
///
/// [phase] 0..1 arası boşta döngü (göz kırpma, sallanma), [flap] 0..1 arası
/// sevinç / zıplama hareketi (kol, kanat, yaprak kaldırma).
CustomPainter guidePainter(
  GuideCharacter guide, {
  MascotMood mood = MascotMood.idle,
  double phase = 0,
  double flap = 0,
}) => switch (guide) {
  GuideCharacter.owl => OwlPainter(mood: mood, phase: phase, flap: flap),
  GuideCharacter.teacherF => TeacherPainter(
    female: true,
    mood: mood,
    phase: phase,
    flap: flap,
  ),
  GuideCharacter.teacherM => TeacherPainter(
    female: false,
    mood: mood,
    phase: phase,
    flap: flap,
  ),
  GuideCharacter.cat => CatPainter(mood: mood, phase: phase, flap: flap),
  GuideCharacter.book => BookPainter(mood: mood, phase: phase, flap: flap),
  GuideCharacter.rose => RosePainter(mood: mood, phase: phase, flap: flap),
};

/// Seçim ekranlarında kullanılan durağan karakter resmi.
class GuidePortrait extends StatelessWidget {
  const GuidePortrait({
    super.key,
    required this.guide,
    this.size = 80,
    this.mood = MascotMood.happy,
  });

  final GuideCharacter guide;
  final double size;
  final MascotMood mood;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: guidePainter(guide, mood: mood, flap: 0.3)),
  );
}

/// Bütün karakterlerin ortak yüz çizimi: gözler, yanaklar ve ağız.
abstract class _FacePainter extends CustomPainter {
  _FacePainter({required this.mood, required this.phase, required this.flap});

  final MascotMood mood;
  final double phase;
  final double flap;

  bool get _blinking => phase > 0.92 && phase < 0.97;

  void face(
    Canvas canvas,
    Offset c,
    double r, {
    Color eyeColor = const Color(0xFF1F2937),
    bool cheeks = true,
    double eyeGap = 0.42,
  }) {
    final happy = mood == MascotMood.happy;
    final oops = mood == MascotMood.oops;
    for (final side in [-1.0, 1.0]) {
      final eye = c.translate(side * r * eyeGap, -r * 0.12);
      if (happy) {
        canvas.drawArc(
          Rect.fromCenter(center: eye, width: r * 0.34, height: r * 0.28),
          math.pi,
          math.pi,
          false,
          Paint()
            ..color = eyeColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.08
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.save();
        canvas.translate(eye.dx, eye.dy);
        canvas.scale(1, _blinking ? 0.12 : 1);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 0.24,
            height: r * 0.3,
          ),
          Paint()..color = eyeColor,
        );
        canvas.drawCircle(
          Offset(-r * 0.04, -r * 0.06),
          r * 0.05,
          Paint()..color = Colors.white,
        );
        canvas.restore();
      }
    }
    if (cheeks) {
      for (final side in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: c.translate(side * r * 0.62, r * 0.22),
            width: r * 0.3,
            height: r * 0.18,
          ),
          Paint()..color = const Color(0x66FB7185),
        );
      }
    }
    final mouthC = c.translate(0, r * 0.34);
    if (mood == MascotMood.talking) {
      final open =
          (math.sin(phase * math.pi * 16).abs() * 0.7 + 0.3) * r * 0.22;
      canvas.drawOval(
        Rect.fromCenter(center: mouthC, width: r * 0.3, height: open),
        Paint()..color = const Color(0xFF9F1239),
      );
    } else if (oops) {
      canvas.drawOval(
        Rect.fromCenter(center: mouthC, width: r * 0.18, height: r * 0.2),
        Paint()..color = const Color(0xFF9F1239),
      );
    } else {
      canvas.drawArc(
        Rect.fromCenter(
          center: mouthC.translate(0, -r * 0.08),
          width: r * (happy ? 0.5 : 0.38),
          height: r * (happy ? 0.36 : 0.24),
        ),
        0.15,
        math.pi - 0.3,
        happy,
        happy
            ? (Paint()..color = const Color(0xFF9F1239))
            : (Paint()
                ..color = const Color(0xFF9F1239)
                ..style = PaintingStyle.stroke
                ..strokeWidth = r * 0.07
                ..strokeCap = StrokeCap.round),
      );
    }
  }

  void shadow(Canvas canvas, Size size) => canvas.drawOval(
    Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.97),
      width: size.width * 0.6,
      height: size.height * 0.07,
    ),
    Paint()..color = const Color(0x33000000),
  );

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.mood != mood || old.phase != phase || old.flap != flap;
}

/// Meryem Öğretmen (başörtülü) ve Yusuf Hoca (takkeli, sakallı).
class TeacherPainter extends _FacePainter {
  TeacherPainter({
    required this.female,
    super.mood = MascotMood.idle,
    super.phase = 0,
    super.flap = 0,
  });

  final bool female;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    shadow(canvas, size);

    final dress = female ? const Color(0xFF8B5CF6) : const Color(0xFF059669);
    final dressDark = female
        ? const Color(0xFF6D28D9)
        : const Color(0xFF047857);
    const skin = Color(0xFFFCD9B8);

    // Gövde (elbise / cübbe)
    final body = Path()
      ..moveTo(w * 0.24, h * 0.95)
      ..quadraticBezierTo(w * 0.22, h * 0.6, w * 0.5, h * 0.56)
      ..quadraticBezierTo(w * 0.78, h * 0.6, w * 0.76, h * 0.95)
      ..close();
    canvas.drawPath(body, Paint()..color = dress);
    // Yaka süsü
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.42, h * 0.58)
        ..lineTo(w * 0.5, h * 0.7)
        ..lineTo(w * 0.58, h * 0.58)
        ..close(),
      Paint()..color = female ? const Color(0xFFFDE68A) : Colors.white,
    );

    // Kollar: sevinçte sağ kol el sallar; elinde kitap tutar.
    final wave = flap * 0.9 + (mood == MascotMood.happy ? 0.5 : 0);
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(w * (0.5 + side * 0.22), h * 0.64);
      canvas.rotate(side > 0 ? -wave : 0.15);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-w * 0.05, 0, w * 0.1, h * 0.22),
          Radius.circular(w * 0.05),
        ),
        Paint()..color = dressDark,
      );
      canvas.drawCircle(Offset(0, h * 0.23), w * 0.045, Paint()..color = skin);
      canvas.restore();
    }
    // Kucakta küçük Kur'an / kitap
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.38, h * 0.82),
          width: w * 0.16,
          height: h * 0.12,
        ),
        Radius.circular(w * 0.015),
      ),
      Paint()..color = const Color(0xFF166534),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(w * 0.38, h * 0.82),
        width: w * 0.06,
        height: h * 0.06,
      ),
      Paint()..color = const Color(0xFFFACC15),
    );

    final headC = Offset(
      w * 0.5,
      h * 0.36 + math.sin(phase * 2 * math.pi) * h * 0.005,
    );
    final r = w * 0.2;

    if (female) {
      // Başörtüsü: başı ve omuzları saran yumuşak şekil
      canvas.drawOval(
        Rect.fromCenter(
          center: headC.translate(0, r * 0.15),
          width: r * 2.55,
          height: r * 2.75,
        ),
        Paint()..color = const Color(0xFFEC4899),
      );
      canvas.drawPath(
        Path()
          ..moveTo(headC.dx - r * 1.2, headC.dy + r * 0.6)
          ..quadraticBezierTo(
            headC.dx,
            headC.dy + r * 2.1,
            headC.dx + r * 1.2,
            headC.dy + r * 0.6,
          )
          ..close(),
        Paint()..color = const Color(0xFFDB2777),
      );
      // Örtü üzerinde küçük çiçek
      _flower(canvas, headC.translate(r * 0.9, -r * 0.65), r * 0.22);
    } else {
      // Kulaklar
      for (final side in [-1.0, 1.0]) {
        canvas.drawCircle(
          headC.translate(side * r * 1.0, r * 0.05),
          r * 0.2,
          Paint()..color = skin,
        );
      }
    }

    // Yüz
    canvas.drawOval(
      Rect.fromCenter(center: headC, width: r * 1.85, height: r * 2.0),
      Paint()..color = skin,
    );

    if (!female) {
      // Kısa sakal
      canvas.drawPath(
        Path()
          ..moveTo(headC.dx - r * 0.92, headC.dy + r * 0.05)
          ..quadraticBezierTo(
            headC.dx - r * 0.8,
            headC.dy + r * 1.25,
            headC.dx,
            headC.dy + r * 1.22,
          )
          ..quadraticBezierTo(
            headC.dx + r * 0.8,
            headC.dy + r * 1.25,
            headC.dx + r * 0.92,
            headC.dy + r * 0.05,
          )
          ..quadraticBezierTo(
            headC.dx + r * 0.6,
            headC.dy + r * 0.75,
            headC.dx,
            headC.dy + r * 0.72,
          )
          ..quadraticBezierTo(
            headC.dx - r * 0.6,
            headC.dy + r * 0.75,
            headC.dx - r * 0.92,
            headC.dy + r * 0.05,
          )
          ..close(),
        Paint()..color = const Color(0xFF6B4423),
      );
      // Beyaz takke
      canvas.drawPath(
        Path()
          ..moveTo(headC.dx - r * 0.95, headC.dy - r * 0.45)
          ..quadraticBezierTo(
            headC.dx,
            headC.dy - r * 1.55,
            headC.dx + r * 0.95,
            headC.dy - r * 0.45,
          )
          ..close(),
        Paint()..color = Colors.white,
      );
      canvas.drawLine(
        headC.translate(-r * 0.9, -r * 0.5),
        headC.translate(r * 0.9, -r * 0.5),
        Paint()
          ..color = const Color(0xFFCBD5E1)
          ..strokeWidth = r * 0.08,
      );
    }

    face(canvas, headC.translate(0, r * 0.05), r * 0.85, eyeGap: 0.45);
  }

  void _flower(Canvas canvas, Offset c, double r) {
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r * 0.7,
        r * 0.55,
        Paint()..color = const Color(0xFFFDF2F8),
      );
    }
    canvas.drawCircle(c, r * 0.45, Paint()..color = const Color(0xFFFACC15));
  }
}

/// Pamuk Kedi: turuncu-beyaz, kuyruğu sallanan sevimli kedi.
class CatPainter extends _FacePainter {
  CatPainter({super.mood = MascotMood.idle, super.phase = 0, super.flap = 0});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    shadow(canvas, size);
    const fur = Color(0xFFFB923C);
    const furDark = Color(0xFFEA580C);
    const white = Color(0xFFFFF7ED);

    // Kuyruk
    final swing = math.sin(phase * 2 * math.pi) * 0.35 + flap * 0.6;
    final tail = Path()
      ..moveTo(w * 0.68, h * 0.85)
      ..cubicTo(
        w * 0.95,
        h * 0.85,
        w * (0.92 + swing * 0.08),
        h * (0.55 - swing * 0.1),
        w * (0.82 + swing * 0.1),
        h * (0.45 - swing * 0.05),
      );
    canvas.drawPath(
      tail,
      Paint()
        ..color = fur
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.09
        ..strokeCap = StrokeCap.round,
    );

    // Gövde
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.76),
        width: w * 0.5,
        height: h * 0.38,
      ),
      Paint()..color = fur,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.8),
        width: w * 0.28,
        height: h * 0.26,
      ),
      Paint()..color = white,
    );
    // Patiler (sevinçte biri kalkar)
    for (final side in [-1.0, 1.0]) {
      final lift = side > 0 ? flap * h * 0.12 : 0.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * (0.5 + side * 0.12), h * 0.93 - lift),
          width: w * 0.14,
          height: h * 0.08,
        ),
        Paint()..color = white,
      );
    }

    final headC = Offset(w * 0.5, h * 0.42);
    final r = w * 0.27;
    // Kulaklar
    for (final side in [-1.0, 1.0]) {
      final ear = Path()
        ..moveTo(headC.dx + side * r * 0.95, headC.dy - r * 0.2)
        ..lineTo(headC.dx + side * r * 0.85, headC.dy - r * 1.15)
        ..lineTo(headC.dx + side * r * 0.25, headC.dy - r * 0.8)
        ..close();
      canvas.drawPath(ear, Paint()..color = fur);
      final inner = Path()
        ..moveTo(headC.dx + side * r * 0.82, headC.dy - r * 0.4)
        ..lineTo(headC.dx + side * r * 0.78, headC.dy - r * 0.95)
        ..lineTo(headC.dx + side * r * 0.42, headC.dy - r * 0.75)
        ..close();
      canvas.drawPath(inner, Paint()..color = const Color(0xFFFBCFE8));
    }
    // Baş
    canvas.drawOval(
      Rect.fromCenter(center: headC, width: r * 2.15, height: r * 1.85),
      Paint()..color = fur,
    );
    // Alın çizgileri
    for (var i = -1; i <= 1; i++) {
      canvas.drawLine(
        headC.translate(i * r * 0.22, -r * 0.88),
        headC.translate(i * r * 0.2, -r * 0.6),
        Paint()
          ..color = furDark
          ..strokeWidth = r * 0.08
          ..strokeCap = StrokeCap.round,
      );
    }
    // Ağız çevresi beyaz
    canvas.drawOval(
      Rect.fromCenter(
        center: headC.translate(0, r * 0.4),
        width: r * 1.0,
        height: r * 0.7,
      ),
      Paint()..color = white,
    );
    face(canvas, headC.translate(0, r * 0.05), r * 0.95, eyeGap: 0.45);
    // Burun ve bıyıklar
    canvas.drawPath(
      Path()
        ..moveTo(headC.dx - r * 0.1, headC.dy + r * 0.12)
        ..lineTo(headC.dx + r * 0.1, headC.dy + r * 0.12)
        ..lineTo(headC.dx, headC.dy + r * 0.24)
        ..close(),
      Paint()..color = const Color(0xFFF472B6),
    );
    final whisker = Paint()
      ..color = const Color(0xFF7C2D12)
      ..strokeWidth = r * 0.04
      ..strokeCap = StrokeCap.round;
    for (final side in [-1.0, 1.0]) {
      for (final dy in [-0.08, 0.08]) {
        canvas.drawLine(
          headC.translate(side * r * 0.45, r * (0.3 + dy)),
          headC.translate(side * r * 1.15, r * (0.22 + dy * 2.2)),
          whisker,
        );
      }
    }
  }
}

/// Kitap Dostu: kapağında yüzü olan, minik kollu bacaklı kitap.
class BookPainter extends _FacePainter {
  BookPainter({super.mood = MascotMood.idle, super.phase = 0, super.flap = 0});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    shadow(canvas, size);
    final tilt = math.sin(phase * 2 * math.pi) * 0.04;
    canvas.save();
    canvas.translate(w / 2, h * 0.55);
    canvas.rotate(tilt);
    canvas.translate(-w / 2, -h * 0.55);

    final limb = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;
    // Bacaklar
    for (final side in [-1.0, 1.0]) {
      canvas.drawLine(
        Offset(w * (0.5 + side * 0.12), h * 0.84),
        Offset(w * (0.5 + side * 0.13), h * 0.94),
        limb,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * (0.5 + side * 0.15), h * 0.95),
          width: w * 0.12,
          height: h * 0.05,
        ),
        Paint()..color = const Color(0xFFEF4444),
      );
    }
    // Kollar: sevinçte ikisi de havaya kalkar
    final up = flap + (mood == MascotMood.happy ? 0.6 : 0);
    for (final side in [-1.0, 1.0]) {
      final shoulder = Offset(w * (0.5 + side * 0.3), h * 0.55);
      final hand =
          shoulder +
          Offset(side * w * 0.12, h * (0.12 - up * 0.3).clamp(-0.2, 0.12));
      canvas.drawLine(shoulder, hand, limb);
      canvas.drawCircle(hand, w * 0.035, Paint()..color = Colors.white);
    }

    // Sayfalar (yan kenar)
    final cover = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.2, h * 0.16, w * 0.6, h * 0.7),
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(
      cover.shift(Offset(w * 0.035, h * 0.02)),
      Paint()..color = const Color(0xFFFFFBEB),
    );
    // Kapak
    canvas.drawRRect(
      cover,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(cover.outerRect),
    );
    // Sırt
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.2, h * 0.16, w * 0.08, h * 0.7),
        Radius.circular(w * 0.04),
      ),
      Paint()..color = const Color(0xFF1E3A8A),
    );
    // Altın süs ve yıldız
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.33, h * 0.22, w * 0.4, h * 0.58),
        Radius.circular(w * 0.04),
      ),
      Paint()
        ..color = const Color(0xFFFACC15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018,
    );
    _star(canvas, Offset(w * 0.53, h * 0.29), w * 0.045);
    // Kurdele ayraç
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.62, h * 0.84)
        ..lineTo(w * 0.62, h * 0.95)
        ..lineTo(w * 0.655, h * 0.92)
        ..lineTo(w * 0.69, h * 0.95)
        ..lineTo(w * 0.69, h * 0.84)
        ..close(),
      Paint()..color = const Color(0xFFEF4444),
    );
    // Yüz için açık renk alan
    final faceC = Offset(w * 0.53, h * 0.52);
    canvas.drawOval(
      Rect.fromCenter(center: faceC, width: w * 0.34, height: h * 0.3),
      Paint()..color = const Color(0xFFFFF7ED),
    );
    face(canvas, faceC, w * 0.15, eyeGap: 0.45);
    canvas.restore();
  }

  void _star(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r : r * 0.45;
      final p = c + Offset(math.cos(a), math.sin(a)) * rr;
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path..close(), Paint()..color = const Color(0xFFFACC15));
  }
}

/// Gül Kız: taç yapraklarının ortasında gülen yüzü olan pembe gül.
class RosePainter extends _FacePainter {
  RosePainter({super.mood = MascotMood.idle, super.phase = 0, super.flap = 0});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    shadow(canvas, size);
    final sway = math.sin(phase * 2 * math.pi) * 0.06;

    // Saksı
    final pot = Path()
      ..moveTo(w * 0.32, h * 0.8)
      ..lineTo(w * 0.68, h * 0.8)
      ..lineTo(w * 0.62, h * 0.96)
      ..lineTo(w * 0.38, h * 0.96)
      ..close();
    canvas.drawPath(pot, Paint()..color = const Color(0xFFF97316));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.29, h * 0.77, w * 0.42, h * 0.06),
        Radius.circular(w * 0.02),
      ),
      Paint()..color = const Color(0xFFEA580C),
    );

    canvas.save();
    canvas.translate(w * 0.5, h * 0.8);
    canvas.rotate(sway);
    canvas.translate(-w * 0.5, -h * 0.8);

    // Sap
    canvas.drawLine(
      Offset(w * 0.5, h * 0.8),
      Offset(w * 0.5, h * 0.45),
      Paint()
        ..color = const Color(0xFF16A34A)
        ..strokeWidth = w * 0.05
        ..strokeCap = StrokeCap.round,
    );
    // Yapraklar (kollar gibi sallanır)
    final lift = flap * 0.8 + (mood == MascotMood.happy ? 0.4 : 0);
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(w * 0.5, h * 0.66);
      canvas.rotate(side * (0.9 - lift));
      canvas.drawOval(
        Rect.fromLTWH(0, -h * 0.045, w * 0.2 * side, h * 0.09),
        Paint()..color = const Color(0xFF22C55E),
      );
      canvas.restore();
    }

    // Taç yaprakları
    final headC = Offset(w * 0.5, h * 0.34);
    final r = w * 0.2;
    for (var i = 0; i < 8; i++) {
      final a = i * 2 * math.pi / 8 + phase * 0.3;
      canvas.drawCircle(
        headC + Offset(math.cos(a), math.sin(a)) * r * 0.95,
        r * 0.6,
        Paint()
          ..color = i.isEven
              ? const Color(0xFFF43F5E)
              : const Color(0xFFE11D48),
      );
    }
    // Yüz
    canvas.drawCircle(
      headC,
      r * 0.95,
      Paint()..color = const Color(0xFFFFE4E6),
    );
    face(canvas, headC, r * 0.85, eyeGap: 0.42);
    canvas.restore();
  }
}
