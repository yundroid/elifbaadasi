import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/user_progress_model.dart';

/// Kaşif çocuk avatarı (Elif / Kerem).
///
/// `assets/images/avatars/<ad>.jpg` (yuvarlak portre) ve `<ad>_full.jpg`
/// (boydan görsel) kullanılır; dosya yoksa çizim yedeğine düşülür.
class ExplorerAvatarView extends StatelessWidget {
  const ExplorerAvatarView({
    super.key,
    required this.avatar,
    this.size = 64,
    this.fullBody = false,
  });

  final ExplorerAvatar avatar;

  /// Portrede çap; boydan görselde yükseklik.
  final double size;
  final bool fullBody;

  static String portraitPath(ExplorerAvatar a) =>
      'assets/images/avatars/${a.name}.jpg';
  static String fullBodyPath(ExplorerAvatar a) =>
      'assets/images/avatars/${a.name}_full.jpg';

  @override
  Widget build(BuildContext context) {
    final fallback = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _AvatarPainter(avatar)),
    );
    if (fullBody) {
      return SizedBox(
        height: size,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.08),
          child: Image.asset(
            fullBodyPath(avatar),
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => fallback,
          ),
        ),
      );
    }
    final ring = avatar == ExplorerAvatar.elif
        ? const Color(0xFFF9A8D4)
        : const Color(0xFF93C5FD);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ring,
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.04),
      child: ClipOval(
        child: Image.asset(
          portraitPath(avatar),
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          cacheWidth: (size * 3).round(),
          errorBuilder: (_, _, _) => fallback,
        ),
      ),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  _AvatarPainter(this.avatar);
  final ExplorerAvatar avatar;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final c = Offset(w / 2, w * 0.55);
    final isElif = avatar == ExplorerAvatar.elif;

    // Arka daire
    canvas.drawCircle(
      size.center(Offset.zero),
      w / 2,
      Paint()
        ..color = isElif ? const Color(0xFFFCE7F3) : const Color(0xFFDBEAFE),
    );

    final skin = Paint()..color = const Color(0xFFF5C9A0);
    final hair = Paint()
      ..color = isElif ? const Color(0xFF5B3A1E) : const Color(0xFF3B2410);

    // Saç (arka)
    if (isElif) {
      // İki örgü
      for (final side in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: c.translate(side * w * 0.3, w * 0.12),
            width: w * 0.16,
            height: w * 0.3,
          ),
          hair,
        );
        canvas.drawCircle(
          c.translate(side * w * 0.3, w * 0.28),
          w * 0.04,
          Paint()..color = const Color(0xFFF472B6),
        );
      }
    }

    // Yüz
    canvas.drawCircle(c, w * 0.27, skin);
    // Saç (ön)
    canvas.drawArc(
      Rect.fromCircle(center: c.translate(0, -w * 0.02), radius: w * 0.28),
      math.pi * 1.05,
      math.pi * 0.9,
      true,
      hair,
    );

    // Kaşif şapkası
    final hatColor = Paint()
      ..color = isElif ? const Color(0xFFF59E0B) : const Color(0xFF65A30D);
    canvas.drawOval(
      Rect.fromCenter(
        center: c.translate(0, -w * 0.2),
        width: w * 0.78,
        height: w * 0.14,
      ),
      hatColor,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: c.translate(0, -w * 0.2),
        width: w * 0.48,
        height: w * 0.42,
      ),
      math.pi,
      math.pi,
      true,
      hatColor,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: c.translate(0, -w * 0.235),
        width: w * 0.48,
        height: w * 0.05,
      ),
      Paint()..color = const Color(0xFF92400E),
    );

    // Gözler
    final eye = Paint()..color = const Color(0xFF1F2937);
    canvas.drawCircle(c.translate(-w * 0.09, w * 0.02), w * 0.03, eye);
    canvas.drawCircle(c.translate(w * 0.09, w * 0.02), w * 0.03, eye);
    // Yanaklar
    final cheek = Paint()..color = const Color(0x55F87171);
    canvas.drawCircle(c.translate(-w * 0.15, w * 0.1), w * 0.04, cheek);
    canvas.drawCircle(c.translate(w * 0.15, w * 0.1), w * 0.04, cheek);
    // Gülümseme
    canvas.drawArc(
      Rect.fromCenter(
        center: c.translate(0, w * 0.08),
        width: w * 0.16,
        height: w * 0.12,
      ),
      0.2,
      math.pi - 0.4,
      false,
      Paint()
        ..color = const Color(0xFF9A3412)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_AvatarPainter old) => old.avatar != avatar;
}
