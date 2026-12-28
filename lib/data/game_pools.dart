import 'dart:math' as math;

import '../core/services/audio_service.dart';
import '../models/island_model.dart';
import '../models/lesson_unit_model.dart';
import 'curriculum_data.dart';
import 'game_levels.dart';

enum GameItemKind { letter, syllable, word }

/// Oyunlarda kullanılan tek bir öğe: harf, hece ya da kelime.
class GameItem {
  GameItem.letter(LetterModel l)
    : id = l.id,
      kind = GameItemKind.letter,
      arabic = l.arabic,
      label = l.name,
      letter = l,
      syllable = null,
      word = null;

  GameItem.syllable(SyllableExample s)
    : id = s.id,
      kind = GameItemKind.syllable,
      arabic = s.arabic,
      label = s.reading,
      letter = null,
      syllable = s,
      word = null;

  GameItem.word(WordModel w)
    : id = w.id,
      kind = GameItemKind.word,
      arabic = w.arabic,
      label = w.reading,
      letter = null,
      syllable = null,
      word = w;

  final String id;
  final GameItemKind kind;
  final String arabic;

  /// Türkçe adı / okunuşu.
  final String label;
  final LetterModel? letter;
  final SyllableExample? syllable;
  final WordModel? word;

  Future<void> play(AudioService audio) => switch (kind) {
    GameItemKind.letter => audio.playLetter(letter!),
    GameItemKind.syllable => audio.playSyllable(syllable!),
    GameItemKind.word => audio.playWord(word!),
  };

  String get assetPath => switch (kind) {
    GameItemKind.letter => AudioService.letterPath(letter!),
    GameItemKind.syllable => AudioService.syllablePath(syllable!),
    GameItemKind.word => AudioService.wordPath(word!),
  };

  /// Harekesiz ilk harf (benzer heceleri bulmak için).
  String get baseChar => arabic.isEmpty ? '' : stripMarks(arabic)[0];

  @override
  bool operator ==(Object other) => other is GameItem && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Hareke Ustası turu: harekesiz gövdeye doğru işareti ya da med harfini koy.
class MarkOption {
  const MarkOption(this.mark, this.name);

  /// Gövdenin sonuna eklenen işaret(ler) ya da med harfi.
  final String mark;
  final String name;

  bool get isLetter => mark == 'ا' || mark == 'ي' || mark == 'و';

  /// Kutucukta gösterilecek biçim: işaretler kesik daire üzerinde.
  String get display => isLetter ? mark : '◌$mark';
}

class MarkRound {
  const MarkRound({
    required this.base,
    required this.answer,
    required this.options,
    required this.correct,
  });

  final String base;
  final SyllableExample answer;
  final List<MarkOption> options;
  final int correct;

  String compose(MarkOption o) => base + o.mark;
}

/// Eksik Parça turu: kelimenin bir parçası boş, doğru parçayı bul.
class MissingRound {
  const MissingRound({
    required this.word,
    required this.blank,
    required this.options,
  });

  final WordModel word;
  final int blank;
  final List<String> options;

  String get answer => word.pieces[blank];
}

/// Arapça hareke işaretleri (tenvin, hareke, şedde, cezm, üstün elif).
bool isMark(int rune) => (rune >= 0x064B && rune <= 0x0652) || rune == 0x0670;

String stripMarks(String s) =>
    String.fromCharCodes(s.runes.where((r) => !isMark(r)));

/// Sondaki işaretleri ayırır: ('رَب', 'َّ').
(String, String) splitTrailingMarks(String s) {
  final runes = s.runes.toList();
  var i = runes.length;
  while (i > 0 && isMark(runes[i - 1])) {
    i--;
  }
  return (
    String.fromCharCodes(runes.sublist(0, i)),
    String.fromCharCodes(runes.sublist(i)),
  );
}

abstract final class GamePools {
  // --- Oyun kimlikleri --------------------------------------------------------

  static const balloons = CurriculumRepository.gameBalloons;
  static const dots = CurriculumRepository.gameDots;
  static const memory = CurriculumRepository.gameMemory;
  static const marks = 'marks';
  static const missing = 'missing';
  static const quiz = 'quiz';
  static const fish = 'fish';
  static const match = 'match';
  static const race = 'race';
  static const mole = 'mole';
  static const wheel = 'wheel';

  /// 100 seviyeli oyunlar (Eğlence Adası'na özel oyunlar tek oturumluk).
  static bool leveled(String gameId) =>
      gameId != quiz && gameId != mole && gameId != wheel;

  /// Adada oynanan oyunlar (sırasıyla).
  static List<String> gamesFor(IslandModel island) => switch (island.section) {
    IslandSection.letters => const [balloons, race, match, dots, fish, memory],
    IslandSection.harakat => const [balloons, marks, race, match, fish, memory],
    IslandSection.words => const [balloons, missing, race, match, fish, memory],
    IslandSection.surahs => const [],
    IslandSection.funfair => const [
      quiz,
      mole,
      wheel,
      race,
      match,
      balloons,
      fish,
      marks,
      missing,
      memory,
    ],
  };

  // --- Öğe havuzları ----------------------------------------------------------

  static List<SyllableExample> syllablesOf(HarakatLessonData h) {
    final map = <String, SyllableExample>{};
    void add(SyllableExample s) {
      // "رَبْ بَ" gibi açıklama amaçlı ayrık yazımlar oyuna girmesin.
      if (!s.arabic.contains(' ')) map[s.id] = s;
    }

    for (final c in h.concepts) {
      c.examples.forEach(add);
      for (final p in c.comparePairs) {
        add(p.first);
        add(p.second);
      }
    }
    for (final q in h.quiz) {
      add(q.answer);
    }
    return map.values.toList();
  }

  static List<GameItem> get allSyllables => [
    for (final h in CurriculumRepository.harakatLessons)
      ...syllablesOf(h).map(GameItem.syllable),
  ].fold(<GameItem>[], (list, i) => list.contains(i) ? list : (list..add(i)));

  /// Adanın oyunlarında kullanılan öğeler.
  static List<GameItem> items(IslandModel island) => switch (island.section) {
    IslandSection.letters => CurriculumRepository.lettersOf(
      island,
    ).map(GameItem.letter).toList(),
    IslandSection.harakat => syllablesOf(
      CurriculumRepository.harakatLessonForIsland(island.id),
    ).map(GameItem.syllable).toList(),
    IslandSection.words =>
      CurriculumRepository.words.map(GameItem.word).toList(),
    IslandSection.surahs => const [],
    IslandSection.funfair => [
      ...CurriculumRepository.letters.map(GameItem.letter),
      ...allSyllables,
      ...CurriculumRepository.words.map(GameItem.word),
    ],
  };

  /// Seviyeye göre havuz: ileri seviyelerde önceki adaların öğeleri de
  /// tekrar için oyuna katılır.
  static List<GameItem> levelPool(IslandModel island, LevelTuning t) {
    final base = items(island);
    if (!t.from(0.45)) return base;
    final extra = switch (island.section) {
      IslandSection.letters => CurriculumRepository.lettersUpTo(
        island,
      ).map(GameItem.letter),
      IslandSection.harakat => [
        for (final h in CurriculumRepository.harakatLessons)
          if (CurriculumRepository.island(h.islandId).index < island.index)
            ...syllablesOf(h).map(GameItem.syllable),
      ],
      _ => const <GameItem>[],
    };
    return [
      ...base,
      for (final e in extra)
        if (!base.contains(e)) e,
    ];
  }

  /// Usta modda çeldirici olarak seçilecek "kafa karıştıran" benzerler.
  static List<GameItem> similar(GameItem item, List<GameItem> pool) {
    final others = pool.where((o) => o != item && o.kind == item.kind);
    return switch (item.kind) {
      GameItemKind.letter =>
        others.where((o) => item.letter!.twinIds.contains(o.id)).toList(),
      GameItemKind.syllable =>
        others.where((o) => o.baseChar == item.baseChar).toList(),
      GameItemKind.word =>
        others
            .where((o) => o.word!.pieces.length == item.word!.pieces.length)
            .toList(),
    };
  }

  static GameItem? itemById(String id) {
    final l = CurriculumRepository.tryLetter(id);
    if (l != null) return GameItem.letter(l);
    for (final s in allSyllables) {
      if (s.id == id) return s;
    }
    for (final w in CurriculumRepository.words) {
      if (w.id == id) return GameItem.word(w);
    }
    return null;
  }

  // --- Hareke Ustası ----------------------------------------------------------

  static const _ustun = MarkOption('َ', 'Üstün');
  static const _esre = MarkOption('ِ', 'Esre');
  static const _otre = MarkOption('ُ', 'Ötre');
  static const _cezm = MarkOption('ْ', 'Cezm');
  static const _ustunTenvin = MarkOption('ً', 'İki Üstün');
  static const _esreTenvin = MarkOption('ٍ', 'İki Esre');
  static const _otreTenvin = MarkOption('ٌ', 'İki Ötre');
  static const _elif = MarkOption('ا', 'Elif');
  static const _ye = MarkOption('ي', 'Ye');
  static const _vav = MarkOption('و', 'Vav');

  static List<MarkRound> markRounds(HarakatLessonData h) {
    final rounds = <MarkRound>[];
    for (final s in syllablesOf(h)) {
      final round = _markRound(s);
      if (round != null) rounds.add(round);
    }
    return rounds;
  }

  static List<MarkRound> markRoundsFor(IslandModel island) =>
      island.section == IslandSection.funfair
      ? CurriculumRepository.harakatLessons.expand(markRounds).toList()
      : markRounds(CurriculumRepository.harakatLessonForIsland(island.id));

  static MarkRound? _markRound(SyllableExample s) {
    final text = s.arabic;
    final last = text.runes.last;
    // Med: son harf elif / ye / vav ve önceki harf uygun harekeli.
    if (!isMark(last)) {
      final lastChar = String.fromCharCode(last);
      final opts = [_elif, _ye, _vav];
      final i = opts.indexWhere((o) => o.mark == lastChar);
      if (i < 0 || text.runes.length < 3) return null;
      return MarkRound(
        base: String.fromCharCodes(text.runes.toList()..removeLast()),
        answer: s,
        options: opts,
        correct: i,
      );
    }
    final (base, trailing) = splitTrailingMarks(text);
    if (stripMarks(base).isEmpty) return null;
    final hasShadda = trailing.contains('ّ');
    if (hasShadda) {
      final sedde = MarkOption(trailing, 'Şedde');
      return MarkRound(
        base: base,
        answer: s,
        options: [sedde, _cezm, _ustun],
        correct: 0,
      );
    }
    if (trailing == _cezm.mark) {
      return MarkRound(
        base: base,
        answer: s,
        options: [_cezm, _ustun, _esre],
        correct: 0,
      );
    }
    // Tek harfli hece (birden çok harfli olanları atla).
    if (stripMarks(text).runes.length != 1) return null;
    final tenvin = [_ustunTenvin, _esreTenvin, _otreTenvin];
    final ti = tenvin.indexWhere((o) => o.mark == trailing);
    if (ti >= 0) {
      // Zorluk: tek hareke ile tenvin karıştırılır.
      final single = [_ustun, _esre, _otre][ti];
      return MarkRound(
        base: base,
        answer: s,
        options: [tenvin[ti], single, tenvin[(ti + 1) % 3]],
        correct: 0,
      );
    }
    final opts = [_ustun, _esre, _otre];
    final i = opts.indexWhere((o) => o.mark == trailing);
    if (i < 0) return null;
    return MarkRound(base: base, answer: s, options: opts, correct: i);
  }

  // --- Eksik Parça ------------------------------------------------------------

  static const _vowels = ['َ', 'ِ', 'ُ', 'ْ'];

  static List<MissingRound> missingRounds(
    math.Random rnd, {
    required int count,
    required int optionCount,
  }) {
    final words = List.of(CurriculumRepository.words)..shuffle(rnd);
    final rounds = <MissingRound>[];
    for (var i = 0; rounds.length < count && i < words.length * 3; i++) {
      final w = words[i % words.length];
      if (w.pieces.length < 2) continue;
      final blank = rnd.nextInt(w.pieces.length);
      final answer = w.pieces[blank];
      final opts = <String>{answer};
      // Aynı harf, farklı hareke: en zor çeldirici.
      final (base, _) = splitTrailingMarks(answer);
      final bare = stripMarks(base);
      if (bare.runes.length == 1) {
        for (final v in List.of(_vowels)..shuffle(rnd)) {
          if (opts.length >= optionCount - 1) break;
          opts.add('$bare$v');
        }
      }
      final otherPieces =
          CurriculumRepository.words
              .expand((o) => o.pieces)
              .where((p) => !opts.contains(p))
              .toList()
            ..shuffle(rnd);
      for (final p in otherPieces) {
        if (opts.length >= optionCount) break;
        opts.add(p);
      }
      rounds.add(
        MissingRound(
          word: w,
          blank: blank,
          options: opts.take(optionCount).toList()..shuffle(rnd),
        ),
      );
    }
    return rounds;
  }

  // --- Ada üstü taşlar --------------------------------------------------------

  /// Haritada adanın üstünde gösterilen, o adada öğretilen yazılar.
  static List<String> badges(IslandModel island) => switch (island.id) {
    'island_7' => const ['بَ', 'بِ', 'بُ'],
    'island_13' => const ['بً', 'بٍ', 'بٌ'],
    'island_8' => const ['اَبْ', 'رَبَّ'],
    'island_9' => const ['بَا', 'بِي', 'بُو'],
    'island_10' => const ['قُلْ', 'هُوَ'],
    _ when island.section == IslandSection.letters =>
      CurriculumRepository.lettersOf(island).map((l) => l.arabic).toList(),
    _ => const [],
  };
}
