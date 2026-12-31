import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/curriculum_data.dart';
import '../../data/game_levels.dart';
import '../../data/game_pools.dart';
import '../../models/island_model.dart';
import '../../models/user_progress_model.dart';
import '../config/app_config.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';

/// main() içinde gerçek örnekle override edilir.
final storageServiceProvider = Provider<StorageService>(
  (ref) => throw UnimplementedError('StorageService main() içinde verilmeli'),
);

final audioServiceProvider = Provider<AudioService>((ref) {
  final audio = AudioService();
  audio.init();
  ref.listen<UserProgress>(progressProvider, (_, next) {
    audio
      ..soundEffects = next.soundEffects
      ..voiceGuidance = next.voiceGuidance
      ..guide = next.guide
      ..adult = next.adult
      ..ageMode = next.ageMode;
  }, fireImmediately: true);
  ref.onDispose(audio.dispose);
  return audio;
});

final progressProvider = NotifierProvider<ProgressNotifier, UserProgress>(
  ProgressNotifier.new,
);

/// Ders/oyun sonucunu kaydettikten sonra arayüze dönen bilgi.
class RecordResult {
  const RecordResult({required this.islandJustCompleted, this.island});
  final bool islandJustCompleted;
  final IslandModel? island;
}

class ProgressNotifier extends Notifier<UserProgress> {
  StorageService get _storage => ref.read(storageServiceProvider);

  /// Bu oturumdan önceki son ziyaret (karşılamada "seni özledim" için).
  DateTime? previousVisit;

  /// Baykuş bu açılışta çocuğu karşıladı mı?
  bool greeted = false;

  @override
  UserProgress build() {
    final p = _storage.loadProgress();
    previousVisit = p.lastPlayedAt;
    return AppConfig.unlockAllForTesting ? p.copyWith(unlockAll: true) : p;
  }

  void _commit(UserProgress next) {
    state = next.copyWith(lastPlayedAt: DateTime.now());
    _storage.saveProgress(state);
  }

  // --- Profil ----------------------------------------------------------------

  void completeOnboarding(
    ExplorerAvatar? avatar,
    AgeMode mode, {
    String name = '',
    bool adult = false,
  }) => _commit(
    state.copyWith(
      avatar: avatar,
      ageMode: mode,
      childName: name.trim(),
      adult: adult,
    ),
  );

  void setAdult(bool v) => _commit(
    // Çocuk moduna geçen yetişkine bir kaşif gerekir.
    state.copyWith(adult: v, avatar: state.avatar ?? ExplorerAvatar.kerem),
  );

  void setChildName(String name) =>
      _commit(state.copyWith(childName: name.trim()));

  void setAvatar(ExplorerAvatar avatar) =>
      _commit(state.copyWith(avatar: avatar));

  void setAgeMode(AgeMode mode) => _commit(state.copyWith(ageMode: mode));

  void setGuide(GuideCharacter guide) => _commit(state.copyWith(guide: guide));

  /// Rehbere yeni ad verir; boş ad varsayılan ada döndürür.
  void setGuideName(GuideCharacter g, String name) {
    final names = Map<String, String>.of(state.guideNames);
    final clean = name.trim();
    if (clean.isEmpty || clean == g.displayName) {
      names.remove(g.name);
    } else {
      names[g.name] = clean.length > 24 ? clean.substring(0, 24) : clean;
    }
    _commit(state.copyWith(guideNames: names));
  }

  void setShowTransliteration(bool v) =>
      _commit(state.copyWith(showTransliteration: v));

  void setSoundEffects(bool v) => _commit(state.copyWith(soundEffects: v));

  void setVoiceGuidance(bool v) => _commit(state.copyWith(voiceGuidance: v));

  void setUnlockAll(bool v) => _commit(state.copyWith(unlockAll: v));

  void addMinutes(int minutes) =>
      _commit(state.copyWith(minutesPlayed: state.minutesPlayed + minutes));

  Future<void> resetProgress() async {
    final keep = UserProgress(
      avatar: state.avatar,
      ageMode: state.ageMode,
      soundEffects: state.soundEffects,
      voiceGuidance: state.voiceGuidance,
      showTransliteration: state.showTransliteration,
    );
    _commit(keep);
  }

  // --- Cevap istatistikleri ----------------------------------------------------

  void recordAnswer({required bool correct, String? unitId}) {
    if (correct) {
      _commit(state.copyWith(correctAnswers: state.correctAnswers + 1));
    } else {
      final mistakes = Map<String, int>.of(state.mistakesByUnit);
      if (unitId != null) mistakes[unitId] = (mistakes[unitId] ?? 0) + 1;
      _commit(
        state.copyWith(
          wrongAnswers: state.wrongAnswers + 1,
          mistakesByUnit: mistakes,
        ),
      );
    }
  }

  // --- Yıldızlar ---------------------------------------------------------------

  /// Harf, hareke dersi, kelime veya sure için yıldız kaydı (en iyisi saklanır).
  RecordResult recordUnit(String unitId, int stars) {
    final map = Map<String, int>.of(state.unitStars);
    map[unitId] = math.max(map[unitId] ?? 0, stars.clamp(1, 3));
    _commit(state.copyWith(unitStars: map));
    return _checkCompletion(_islandOfUnit(unitId));
  }

  RecordResult recordGame(String islandId, String gameId, int stars) {
    final map = Map<String, int>.of(state.gameStars);
    final key = '$islandId:$gameId';
    map[key] = math.max(map[key] ?? 0, stars.clamp(1, 3));
    _commit(state.copyWith(gameStars: map));
    return _checkCompletion(CurriculumRepository.island(islandId));
  }

  /// Bir oyun seviyesinin sonucu. [kLevelsForBridge]. seviye geçilince oyun
  /// köprü için sayılır.
  RecordResult recordLevel(
    String islandId,
    String gameId,
    int level,
    int stars,
  ) {
    final key = '$islandId:$gameId';
    final levels = Map<String, int>.of(state.gameLevels);
    levels[key] = math.max(levels[key] ?? 0, level);
    final ls = Map<String, int>.of(state.levelStars);
    final lk = '$key:$level';
    ls[lk] = math.max(ls[lk] ?? 0, stars.clamp(1, 3));
    _commit(state.copyWith(gameLevels: levels, levelStars: ls));
    if ((levels[key] ?? 0) >= kLevelsForBridge) {
      return recordGame(islandId, gameId, stars);
    }
    return const RecordResult(islandJustCompleted: false);
  }

  IslandModel? _islandOfUnit(String unitId) {
    for (final island in CurriculumRepository.islands) {
      if (island.unitIds.contains(unitId)) return island;
    }
    return null;
  }

  RecordResult _checkCompletion(IslandModel? island) {
    if (island == null || state.completedIslands.contains(island.id)) {
      return const RecordResult(islandJustCompleted: false);
    }
    if (!IslandRules.isComplete(state, island)) {
      return const RecordResult(islandJustCompleted: false);
    }
    _commit(
      state.copyWith(completedIslands: {...state.completedIslands, island.id}),
    );
    return RecordResult(islandJustCompleted: true, island: island);
  }
}

/// Ada kilit/tamamlanma kuralları (saf fonksiyonlar, test edilebilir).
/// Deniz Feneri'nin tamamlanması için öğrenilmesi gereken sure/dua sayısı.
const int kSurahsForBridge = 7;

abstract final class IslandRules {
  static bool isUnlocked(UserProgress p, IslandModel island) {
    if (p.unlockAll || island.index == 0) return true;
    final prev = CurriculumRepository.islands[island.index - 1];
    return p.completedIslands.contains(prev.id);
  }

  static bool isComplete(UserProgress p, IslandModel island) {
    final unitsDone = island.section == IslandSection.surahs
        // Deniz Feneri'nde sure çok: herhangi 7 sure/dua yeter.
        ? island.unitIds.where((u) => p.starsFor(u) > 0).length >=
              math.min(kSurahsForBridge, island.unitIds.length)
        : island.unitIds.every((u) => p.starsFor(u) > 0);
    return unitsDone && gamesDone(p, island) >= requiredGames(island);
  }

  /// Köprüyü açmak için bitirilmesi gereken oyun sayısı: adada birçok oyun
  /// var, çocuk sevdiği herhangi üçünü bitirince köprü açılır.
  static int requiredGames(IslandModel island) =>
      math.min(3, GamePools.gamesFor(island).length);

  static int gamesDone(UserProgress p, IslandModel island) =>
      GamePools.gamesFor(island)
          .where((g) => p.gameStarsFor(island.id, g) > 0)
          .length;

  /// Adanın dersleri bitti mi? (ada sonu oyunlarının kilidi)
  static bool lettersDone(UserProgress p, IslandModel island) =>
      p.unlockAll || island.unitIds.every((u) => p.starsFor(u) > 0);

  /// Ada dersleri bitince bütün oyunlar açıktır; çocuk istediğini seçer.
  static bool isGameUnlocked(UserProgress p, IslandModel island, int i) =>
      p.unlockAll ||
      island.section == IslandSection.funfair ||
      lettersDone(p, island);

  /// Adadaki harfler sırayla açılır.
  static bool isUnitUnlocked(UserProgress p, IslandModel island, int i) =>
      p.unlockAll || i == 0 || p.starsFor(island.unitIds[i - 1]) > 0;

  /// Haritada gösterilecek 0..3 ada yıldızı.
  static int islandStars(UserProgress p, IslandModel island) {
    final values = <int>[
      ...island.unitIds.map(p.starsFor),
      ...GamePools.gamesFor(island).map((g) => p.gameStarsFor(island.id, g)),
    ];
    if (values.isEmpty || values.every((v) => v == 0)) return 0;
    final avg = values.fold<int>(0, (a, b) => a + b) / values.length;
    return avg.round().clamp(0, 3);
  }

  /// Hata sayısına göre yıldız.
  static int starsForMistakes(int mistakes) => mistakes == 0
      ? 3
      : mistakes <= 2
      ? 2
      : 1;
}
