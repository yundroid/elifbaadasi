import 'dart:math' as math;

import 'package:elif_ba_adasi/core/providers/app_providers.dart';
import 'package:elif_ba_adasi/core/services/audio_service.dart';
import 'package:elif_ba_adasi/data/curriculum_data.dart';
import 'package:elif_ba_adasi/data/game_pools.dart';
import 'package:elif_ba_adasi/features/letter_lesson/widgets/dot_placement_board.dart';
import 'package:elif_ba_adasi/features/letter_lesson/widgets/letter_tracing_canvas.dart';
import 'package:elif_ba_adasi/features/mini_games/memory_chest_game.dart';
import 'package:elif_ba_adasi/models/lesson_unit_model.dart';
import 'package:elif_ba_adasi/models/user_progress_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Harf çizimi (TracingModel)', () {
    TracingModel modelFor(String id, AgeMode mode) => TracingModel(
      strokes: CurriculumRepository.letter(id).strokes,
      threshold: mode.tracingThreshold,
      tolerance: mode.tracingTolerance,
    );

    test('yolu baştan sona izlemek çizimi tamamlar', () {
      for (final l in CurriculumRepository.letters) {
        final m = modelFor(l.id, AgeMode.big);
        expect(m.waypoints.length, greaterThan(3), reason: l.id);
        for (final path in m.paths) {
          for (var i = 1; i < path.length; i++) {
            m.touchSegment(path[i - 1], path[i]);
          }
        }
        expect(m.isComplete, isTrue, reason: l.id);
      }
    });

    test('yolun yarısını çizmek yetmez', () {
      final m = modelFor('be', AgeMode.little);
      final path = m.paths.first;
      final half = path.sublist(0, path.length ~/ 3);
      for (var i = 1; i < half.length; i++) {
        m.touchSegment(half[i - 1], half[i]);
      }
      expect(m.isComplete, isFalse);
      expect(m.progress, lessThan(0.8));
    });

    test('rastgele karalama harfi tamamlamaz', () {
      final m = modelFor('cim', AgeMode.big);
      // Köşelerde gezinmek
      m.touchSegment(const Offset(0, 0), const Offset(1, 0));
      m.touchSegment(const Offset(1, 1), const Offset(0, 1));
      expect(m.isComplete, isFalse);
    });

    test('minik kaşif modu daha toleranslı', () {
      expect(AgeMode.little.tracingThreshold, 0.8);
      expect(AgeMode.big.tracingThreshold, 0.9);
      expect(
        AgeMode.little.tracingTolerance,
        greaterThan(AgeMode.big.tracingTolerance),
      );
    });

    test('resample uçları korur', () {
      const pts = [Offset(0, 0), Offset(1, 0)];
      final r = TracingModel.resample(pts, 0.1);
      expect(r.first, pts.first);
      expect((r.last - pts.last).distance, lessThan(1e-9));
      expect(r.length, 11);
    });
  });

  group('Nokta yerleştirme', () {
    test('doğru bölge ve sayı', () {
      final te = CurriculumRepository.letter('te');
      expect(isDotPlacementCorrect(te, {DotZone.above: 2}), isTrue);
      expect(isDotPlacementCorrect(te, {DotZone.above: 1}), isFalse);
      expect(isDotPlacementCorrect(te, {DotZone.below: 2}), isFalse);
      expect(
        isDotPlacementCorrect(te, {DotZone.above: 2, DotZone.below: 1}),
        isFalse,
      );
      final ha = CurriculumRepository.letter('ha');
      expect(isDotPlacementCorrect(ha, {}), isTrue);
      expect(isDotPlacementCorrect(ha, {DotZone.above: 1}), isFalse);
    });
  });

  group('Hafıza destesi', () {
    test('6 ve 8 kartlık desteler çift çift', () {
      final pool = CurriculumRepository.lettersOf(
        CurriculumRepository.islands.first,
      );
      for (final count in [6, 8]) {
        final deck = MemoryChestGameStateHelpers.deck(pool, count);
        expect(deck, hasLength(count));
        final counts = <String, int>{};
        for (final c in deck) {
          counts[c.item.id] = (counts[c.item.id] ?? 0) + 1;
        }
        expect(counts.values.every((v) => v == 2), isTrue);
      }
    });
  });

  group('Ada kuralları', () {
    final island1 = CurriculumRepository.islands[0];
    final island2 = CurriculumRepository.islands[1];

    test('ilk ada açık, ikincisi kilitli', () {
      const p = UserProgress();
      expect(IslandRules.isUnlocked(p, island1), isTrue);
      expect(IslandRules.isUnlocked(p, island2), isFalse);
      expect(
        IslandRules.isUnlocked(p.copyWith(unlockAll: true), island2),
        isTrue,
      );
    });

    test('harf adası: 5 harf + 3 oyun ile tamamlanır', () {
      var p = UserProgress(
        unitStars: {for (final id in island1.unitIds) id: 2},
      );
      expect(IslandRules.lettersDone(p, island1), isTrue);
      expect(IslandRules.isComplete(p, island1), isFalse);
      p = p.copyWith(
        gameStars: {
          for (final g in CurriculumRepository.miniGames) '${island1.id}:$g': 3,
        },
      );
      expect(IslandRules.isComplete(p, island1), isTrue);
      expect(IslandRules.islandStars(p, island1), inInclusiveRange(2, 3));
    });

    test('harfler sırayla açılır', () {
      final p = UserProgress(unitStars: {island1.unitIds[0]: 1});
      expect(IslandRules.isUnitUnlocked(p, island1, 1), isTrue);
      expect(IslandRules.isUnitUnlocked(p, island1, 2), isFalse);
    });

    test('hata sayısına göre yıldız', () {
      expect(IslandRules.starsForMistakes(0), 3);
      expect(IslandRules.starsForMistakes(2), 2);
      expect(IslandRules.starsForMistakes(5), 1);
    });
  });

  group('UserProgress JSON', () {
    test('gidiş-dönüş', () {
      final p = UserProgress(
        avatar: ExplorerAvatar.kerem,
        ageMode: AgeMode.big,
        unitStars: const {'be': 3},
        gameStars: const {'island_1:memory': 2},
        completedIslands: const {'island_1'},
        correctAnswers: 10,
        wrongAnswers: 2,
        mistakesByUnit: const {'te': 2},
        minutesPlayed: 12,
        lastPlayedAt: DateTime(2026, 12, 1),
        showTransliteration: false,
        unlockAll: true,
      );
      final back = UserProgress.fromJson(p.toJson());
      expect(back.avatar, ExplorerAvatar.kerem);
      expect(back.ageMode, AgeMode.big);
      expect(back.unitStars, {'be': 3});
      expect(back.gameStars, {'island_1:memory': 2});
      expect(back.completedIslands, {'island_1'});
      expect(back.totalStars, 5);
      expect(back.accuracy, closeTo(10 / 12, 1e-9));
      expect(back.lastPlayedAt, DateTime(2026, 12, 1));
      expect(back.showTransliteration, isFalse);
      expect(back.unlockAll, isTrue);
    });

    test('bozuk/eksik veri güvenli varsayılanlara düşer', () {
      final p = UserProgress.fromJson({'avatar': 'yok', 'ageMode': 42});
      expect(p.avatar, isNull);
      expect(p.ageMode, AgeMode.little);
      expect(p.hasProfile, isFalse);
    });
  });

  group('Karaoke zaman çizelgesi', () {
    test('artan ve 1 ile biten', () {
      final t = AudioService.wordTimeline([
        'قُلْ',
        'هُوَ',
        'اللّٰهُ',
        'اَحَدٌ',
      ]);
      expect(t.last, closeTo(1, 1e-9));
      for (var i = 1; i < t.length; i++) {
        expect(t[i], greaterThan(t[i - 1]));
      }
      expect(AudioService.wordIndexAt(t, 0), 0);
      expect(AudioService.wordIndexAt(t, 1), 3);
    });
  });

  test('rehber sesi: yetişkinde doğal, küçüklerde yavaş, kedi ince', () {
    final a = AudioService();
    a
      ..adult = true
      ..guide = GuideCharacter.owl;
    expect(a.voiceProfile(), (1.0, 0.5));
    a
      ..adult = false
      ..ageMode = AgeMode.little
      ..guide = GuideCharacter.cat;
    final little = a.voiceProfile();
    a.ageMode = AgeMode.big;
    final big = a.voiceProfile();
    expect(little.$2, lessThan(big.$2));
    expect(big.$1, greaterThan(1.3));
    a.guide = GuideCharacter.teacherM;
    expect(a.voiceProfile().$1, lessThan(1.0));
  });

  test('rehber adı: özel ad kaydedilir, boş ad varsayılana döner', () {
    var p = const UserProgress(guideNames: {'owl': 'Hüthüt'});
    expect(p.guideName(GuideCharacter.owl), 'Hüthüt');
    expect(p.guideName(GuideCharacter.cat), 'Pamuk Kedi');
    p = UserProgress.fromJson(p.toJson());
    expect(p.guideName(), 'Hüthüt');
  });
}

/// Test için deste oluşturucuya erişim.
abstract final class MemoryChestGameStateHelpers {
  static List<MemoryCard> deck(List<LetterModel> pool, int count) =>
      buildMemoryDeck(
        pool.map(GameItem.letter).toList(),
        cardCount: count,
        nameCards: false,
        random: math.Random(1),
      );
}
