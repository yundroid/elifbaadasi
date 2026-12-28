import 'dart:math' as math;

import '../models/user_progress_model.dart';

/// Ada oyunlarındaki seviye sayısı.
const int kGameLevelCount = 100;

/// Bir oyunun köprüyü açmaya sayılması için geçilmesi gereken seviye.
const int kLevelsForBridge = 3;

/// Bir seviyenin zorluk ayarı. Her oyun kendi değerlerini [lerp] ve [steps]
/// ile buradan türetir; böylece 100 seviye boyunca zorluk düzgünce artar.
///
/// Eğri: 1. seviye alışma seviyesidir; 2. seviyede belirgin bir sıçrama olur,
/// sonra zorluk yavaşlayarak 100. seviyeye kadar yükselir. Her 10. seviye
/// daha uzun bir "büyük seviye"dir.
class LevelTuning {
  const LevelTuning(this.level, this.mode);

  final int level;
  final AgeMode mode;

  bool get big => mode == AgeMode.big;

  /// 0 (kolay) .. 1 (en zor).
  double get d {
    if (level <= 1) return 0;
    final t = math.log(level) / math.log(kGameLevelCount);
    return (0.18 + 0.82 * t).clamp(0.0, 1.0);
  }

  /// Her 10. seviye: daha uzun ve kutlamalı.
  bool get isBoss => level % 10 == 0;

  double lerp(double easy, double hard) => easy + (hard - easy) * d;

  int lerpInt(int easy, int hard) =>
      (lerp(easy.toDouble(), hard.toDouble())).round() + (isBoss ? 1 : 0);

  /// Belirli bir zorluktan itibaren açılan özellik.
  bool from(double threshold) => d >= threshold;
}
