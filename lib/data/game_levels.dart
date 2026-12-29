import 'dart:math' as math;

import '../models/island_model.dart';
import '../models/user_progress_model.dart';
import 'curriculum_data.dart';

/// Eğlence Adası oyunlarındaki seviye sayısı: asıl meydan okuma burada.
const int kFunfairLevelCount = 100;

/// Ada oyunlarındaki seviye sayısı: alıştırma için kısa tutulur.
const int kIslandLevelCount = 10;

/// Bir adadaki oyunun seviye sayısı.
int levelCountFor(String islandId) =>
    CurriculumRepository.island(islandId).section == IslandSection.funfair
    ? kFunfairLevelCount
    : kIslandLevelCount;

/// Bir oyunun köprüyü açmaya sayılması için geçilmesi gereken seviye.
const int kLevelsForBridge = 3;

/// Bir seviyenin zorluk ayarı. Her oyun kendi değerlerini [lerp] ve [steps]
/// ile buradan türetir; böylece seviyeler boyunca zorluk düzgünce artar.
///
/// Eğri: 1. seviye alışma seviyesidir; 2. seviyede belirgin bir sıçrama olur,
/// sonra zorluk yavaşlayarak son seviyeye kadar yükselir. Her 10. seviye
/// daha uzun bir "büyük seviye"dir.
class LevelTuning {
  const LevelTuning(
    this.level,
    this.mode, {
    this.max = kFunfairLevelCount,
    this.cap = 1,
  });

  /// Adanın seviye sayısına göre ayar. Ada oyunları alıştırmadır: 10. seviyede
  /// bile Eğlence Adası'nın en zor seviyelerine ulaşmaz.
  factory LevelTuning.of(String islandId, int level, AgeMode mode) {
    final count = levelCountFor(islandId);
    return LevelTuning(
      level,
      mode,
      max: count,
      cap: count == kFunfairLevelCount ? 1 : 0.7,
    );
  }

  final int level;
  final AgeMode mode;

  /// Son seviye.
  final int max;

  /// Son seviyedeki zorluk (0..1).
  final double cap;

  bool get big => mode == AgeMode.big;

  /// 0 (kolay) .. 1 (en zor).
  double get d {
    if (level <= 1) return 0;
    final t = math.log(level) / math.log(max);
    return ((0.18 + 0.82 * t) * cap).clamp(0.0, 1.0);
  }

  /// Her 10. seviye: daha uzun ve kutlamalı.
  bool get isBoss => level % 10 == 0;

  bool get isLast => level >= max;

  double lerp(double easy, double hard) => easy + (hard - easy) * d;

  int lerpInt(int easy, int hard) =>
      (lerp(easy.toDouble(), hard.toDouble())).round() + (isBoss ? 1 : 0);

  /// Belirli bir zorluktan itibaren açılan özellik.
  bool from(double threshold) => d >= threshold;
}
