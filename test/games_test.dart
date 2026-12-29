import 'package:elif_ba_adasi/features/mini_games/letter_match_game.dart';

import 'dart:math' as math;

import 'package:elif_ba_adasi/core/providers/app_providers.dart';
import 'package:elif_ba_adasi/data/curriculum_data.dart';
import 'package:elif_ba_adasi/data/game_levels.dart';
import 'package:elif_ba_adasi/data/game_pools.dart';
import 'package:elif_ba_adasi/data/voice_lines.dart';
import 'package:elif_ba_adasi/features/mini_games/grand_quiz_game.dart';
import 'package:elif_ba_adasi/features/mini_games/letter_wheel_game.dart';
import 'package:elif_ba_adasi/models/island_model.dart';
import 'package:elif_ba_adasi/models/user_progress_model.dart';
import 'package:elif_ba_adasi/features/mini_games/widgets/game_widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('her adanın oyunları ve öğeleri var (Deniz Feneri hariç)', () {
    for (final island in CurriculumRepository.islands) {
      final games = GamePools.gamesFor(island);
      if (island.section == IslandSection.surahs) {
        expect(games, isEmpty);
        continue;
      }
      expect(games, isNotEmpty, reason: island.id);
      expect(
        GamePools.items(island).length,
        greaterThanOrEqualTo(3),
        reason: island.id,
      );
    }
  });

  test('Eğlence Adası deniz fenerinden sonra ve 10 oyunlu', () {
    final last = CurriculumRepository.islands.last;
    expect(last.section, IslandSection.funfair);
    expect(
      CurriculumRepository.islands[last.index - 1].section,
      IslandSection.surahs,
    );
    expect(GamePools.gamesFor(last), hasLength(10));
    expect(GamePools.gamesFor(last).take(3), [
      GamePools.quiz,
      GamePools.mole,
      GamePools.wheel,
    ]);
  });

  test('hareke ustası turları: doğru seçenek cevabı oluşturur', () {
    for (final h in CurriculumRepository.harakatLessons) {
      final rounds = GamePools.markRounds(h);
      expect(rounds.length, greaterThanOrEqualTo(3), reason: h.id);
      for (final r in rounds) {
        expect(
          stripMarks(r.compose(r.options[r.correct])),
          stripMarks(r.answer.arabic),
        );
        // Harekeler de aynı (sıra farkı gözetmeden).
        final want = r.answer.arabic.runes.toList()..sort();
        final got = r.compose(r.options[r.correct]).runes.toList()..sort();
        expect(got, want, reason: r.answer.id);
        expect(r.options.map((o) => o.mark).toSet().length, r.options.length);
      }
    }
  });

  test('eksik parça: cevap seçeneklerde ve seçenekler benzersiz', () {
    final rounds = GamePools.missingRounds(
      math.Random(3),
      count: 20,
      optionCount: 4,
    );
    expect(rounds, hasLength(20));
    for (final r in rounds) {
      expect(r.options, contains(r.answer));
      expect(r.options.toSet().length, r.options.length);
      expect(r.options.length, 4);
    }
  });

  test('büyük yarışma: her soru türü üretilir, doğru cevap tek', () {
    for (final hard in [false, true]) {
      final qs = buildQuiz(
        math.Random(7),
        count: 40,
        optionCount: hard ? 4 : 3,
        hard: hard,
      );
      expect(qs, hasLength(40));
      expect(
        qs.map((q) => q.kind).toSet().length,
        hard ? QuizKind.values.length : QuizKind.values.length - 1,
      );
      for (final q in qs) {
        expect(q.options.length, hard ? 4 : 3, reason: q.kind.name);
        expect(q.options.map((o) => o.arabic).toSet().length, q.options.length);
        switch (q.kind) {
          case QuizKind.sedde:
            expect(
              q.options.where((o) => o.arabic.contains('ّ')),
              hasLength(1),
            );
          case QuizKind.cezm:
            expect(
              q.options.where((o) => o.arabic.contains('ْ')),
              hasLength(1),
            );
          default:
            break;
        }
      }
    }
  });

  test('hareke adası oyunlar bitmeden tamamlanmaz', () {
    final island = CurriculumRepository.island('island_7');
    var p = const UserProgress();
    expect(IslandRules.isGameUnlocked(p, island, 1), isFalse);
    p = UserProgress(unitStars: const {'harakat_7': 3});
    expect(IslandRules.isComplete(p, island), isFalse);
    // Ders bitince bütün oyunlar açılır.
    expect(IslandRules.isGameUnlocked(p, island, 3), isTrue);
    final games = GamePools.gamesFor(island);
    p = p.copyWith(
      gameStars: {for (final g in games.take(2)) 'island_7:$g': 2},
    );
    expect(IslandRules.isComplete(p, island), isFalse);
    // Herhangi üç oyun köprüyü açar.
    p = p.copyWith(
      gameStars: {for (final g in games.skip(1).take(3)) 'island_7:$g': 2},
    );
    expect(IslandRules.isComplete(p, island), isTrue);
  });

  test('usta modda hafıza 12 kart', () {
    expect(AgeMode.big.memoryCardCount, 12);
    expect(AgeMode.little.memoryCardCount, 6);
  });

  test('LevelPlan seviye sınırlarını doğru hesaplar', () {
    const plan = LevelPlan([4, 5, 6]);
    expect(plan.total, 15);
    expect(plan.levelOf(0), 0);
    expect(plan.levelOf(3), 0);
    expect(plan.levelOf(4), 1);
    expect(plan.levelOf(14), 2);
    expect(plan.startOf(2), 9);
    expect(plan.startsLevel(4), isTrue);
    expect(plan.startsLevel(9), isTrue);
    expect(plan.startsLevel(5), isFalse);
    expect(plan.startsLevel(0), isFalse);
  });

  test('starsForRun hata oranına göre yıldız verir', () {
    expect(starsForRun(0, 20), 3);
    expect(starsForRun(5, 20), 2);
    expect(starsForRun(10, 20), 1);
  });

  test('Üçle Patlat tahtası: başta eşleşme yok, hamle var, düşme doğru', () {
    for (var seed = 0; seed < 20; seed++) {
      final b = MatchBoard(7, 6, 5, math.Random(seed));
      expect(b.findMatches(), isEmpty);
      expect(b.findMoves(), isNotEmpty);
      final move = b.findMoves().first;
      b.swap(move.$1, move.$2);
      final m = b.findMatches();
      expect(m.length, greaterThanOrEqualTo(3));
      b.collapse(m);
      for (final row in b.grid) {
        expect(row.every((t) => t != null), isTrue);
      }
    }
  });

  test('tenvin adası: hareke ustası turları ve yarışma soruları', () {
    final island = CurriculumRepository.island('island_13');
    expect(island.section, IslandSection.harakat);
    final rounds = GamePools.markRoundsFor(island);
    expect(rounds, isNotEmpty);
    for (final r in rounds) {
      expect(r.compose(r.options[r.correct]), r.answer.arabic);
    }
    final quiz = buildQuiz(
      math.Random(1),
      count: 40,
      optionCount: 4,
      hard: true,
    );
    final tenvin = quiz.where((q) => q.kind == QuizKind.tenvin).toList();
    expect(tenvin, isNotEmpty);
    for (final q in tenvin) {
      final withTenvin = q.options.where(
        (o) => o.arabic.runes.any((r) => r >= 0x064B && r <= 0x064D),
      );
      expect(withTenvin, hasLength(1));
    }
  });

  test(
    'seviye zorluğu: 1 ısınma, 2 zor; adada 10, Eğlence Adası\'nda 100 seviye',
    () {
      expect(levelCountFor('island_1'), kIslandLevelCount);
      expect(levelCountFor('island_12'), kFunfairLevelCount);
      for (final mode in AgeMode.values) {
        for (final id in ['island_1', 'island_12']) {
          final max = levelCountFor(id);
          expect(LevelTuning.of(id, 1, mode).d, 0);
          expect(LevelTuning.of(id, 2, mode).d, greaterThan(0.25));
          for (var l = 2; l <= max; l++) {
            expect(
              LevelTuning.of(id, l, mode).d,
              greaterThanOrEqualTo(LevelTuning.of(id, l - 1, mode).d),
            );
          }
          expect(LevelTuning.of(id, max, mode).isLast, isTrue);
        }
        // Ada oyunları alıştırmadır: en zor Eğlence Adası seviyelerine varmaz.
        expect(LevelTuning.of('island_1', 10, mode).d, lessThan(0.75));
        expect(LevelTuning.of('island_12', 100, mode).d, closeTo(1, 1e-9));
      }
    },
  );

  test('seviye havuzu ileri seviyede önceki adaları da katar', () {
    final island = CurriculumRepository.islands[2];
    final easy = GamePools.levelPool(island, const LevelTuning(1, AgeMode.big));
    final hard = GamePools.levelPool(
      island,
      const LevelTuning(80, AgeMode.big),
    );
    expect(hard.length, greaterThan(easy.length));
    expect(hard.toSet().length, hard.length);
  });

  test('seviye ilerlemesi JSON ile saklanır', () {
    final p = const UserProgress().copyWith(
      gameLevels: const {'island_1:fish': 12},
      levelStars: const {'island_1:fish:12': 3},
    );
    final back = UserProgress.fromJson(p.toJson());
    expect(back.levelReached('island_1', 'fish'), 12);
    expect(back.levelStarsFor('island_1', 'fish', 12), 3);
    expect(back.levelReached('island_1', 'race'), 0);
  });

  test('Şans Çarkı: her dilimin soru türü soru üretir', () {
    final rnd = math.Random(3);
    for (final slice in wheelSlices) {
      final kinds = slice.kinds;
      if (kinds == null) continue;
      for (final hard in [false, true]) {
        final q = buildQuiz(
          rnd,
          count: 5,
          optionCount: hard ? 4 : 3,
          hard: hard,
          only: kinds,
        );
        expect(q, hasLength(5), reason: slice.label);
        for (final x in q) {
          expect(x.options.toSet(), hasLength(x.options.length));
          expect(x.kind, isIn(kinds), reason: slice.label);
        }
      }
    }
  });

  test('karşılama: adıyla selamlar ve kaldığı yeri söyler', () {
    var p = const UserProgress(
      avatar: ExplorerAvatar.elif,
      childName: 'Zeynep',
    );
    expect(VoiceLines.greeting(p).text, contains('Merhaba Zeynep'));
    expect(VoiceLines.greeting(p).key, isEmpty);
    expect(VoiceLines.greeting(p).fallbackKey, VoiceLines.welcomeFirst.key);
    p = p.copyWith(unitStars: const {'elif': 3, 'be': 2});
    final g = VoiceLines.greeting(
      p,
      previousVisit: DateTime.now().subtract(const Duration(days: 2)),
    );
    expect(g.text, contains('özledim'));
    expect(g.text, contains('Te harfi'));
    expect(VoiceLines.praise(p).text, contains('Zeynep'));
    expect(const UserProgress(avatar: ExplorerAvatar.kerem).callName, 'Kerem');
  });
}
