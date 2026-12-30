import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/game_pools.dart';
import '../../data/voice_lines.dart';
import '../../models/lesson_unit_model.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/game_fx.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import 'mini_games_hub_screen.dart';
import 'widgets/game_widgets.dart';

enum QuizKind {
  hearLetter,
  nameLetter,
  hearSyllable,
  sedde,
  cezm,
  tenvin,
  med,
  hearWord,
}

class QuizQuestion {
  const QuizQuestion({
    required this.kind,
    required this.prompt,
    required this.options,
    required this.correct,
    this.sound,
  });

  final QuizKind kind;
  final VoiceLine prompt;

  /// Soruda dinletilen öğe (yoksa yalnızca soru okunur).
  final GameItem? sound;
  final List<GameItem> options;
  final int correct;

  GameItem get answer => options[correct];
}

List<GameItem> _concept(String id) => [
  for (final h in CurriculumRepository.harakatLessons)
    for (final c in h.concepts)
      if (c.id == id) ...[
        ...c.examples.map(GameItem.syllable),
        for (final p in c.comparePairs)
          if (!p.second.arabic.contains(' ')) GameItem.syllable(p.second),
      ],
];

/// Saf soru üretici (test edilebilir). Bütün müfredatı karıştırır: harfler,
/// harekeler, cezm, şedde, med ve kelimeler.
List<QuizQuestion> buildQuiz(
  math.Random rnd, {
  required int count,
  required int optionCount,
  required bool hard,
  List<QuizKind>? only,

  /// Verilirse harf soruları yalnızca bu harflerden sorulur.
  List<LetterModel>? letterPool,

  /// Verilirse hece soruları yalnızca bu hecelerden sorulur.
  List<SyllableExample>? syllablePool,
}) {
  final letters = (letterPool ?? CurriculumRepository.letters)
      .map(GameItem.letter)
      .toList();
  final short = syllablePool != null
      ? syllablePool.map(GameItem.syllable).toList()
      : [
          ..._concept('ustun'),
          ..._concept('esre'),
          ..._concept('otre'),
        ].where((s) => stripMarks(s.arabic).runes.length == 1).toList();
  final sedde = _concept('sedde');
  final tenvin = [
    ..._concept('tenvin_ustun'),
    ..._concept('tenvin_esre'),
    ..._concept('tenvin_otre'),
  ];
  final cezm = _concept('cezm');
  final med = [
    ..._concept('med_elif'),
    ..._concept('med_ye'),
    ..._concept('med_vav'),
  ];
  final words = CurriculumRepository.words.map(GameItem.word).toList();
  final plainSyllables = [...short, ..._concept('med_elif')];

  final kinds = [
    QuizKind.hearLetter,
    if (hard) QuizKind.nameLetter,
    QuizKind.hearSyllable,
    QuizKind.sedde,
    QuizKind.cezm,
    QuizKind.tenvin,
    QuizKind.med,
    QuizKind.hearWord,
  ];

  List<GameItem> pickOptions(
    GameItem answer,
    List<GameItem> similar,
    List<GameItem> others,
  ) {
    final opts = <GameItem>[answer];
    final labels = {answer.arabic};
    for (final list in [
      List.of(similar)..shuffle(rnd),
      List.of(others)..shuffle(rnd),
    ]) {
      for (final o in list) {
        if (opts.length >= optionCount) break;
        if (labels.add(o.arabic)) opts.add(o);
      }
    }
    return opts..shuffle(rnd);
  }

  QuizQuestion make(QuizKind kind) {
    GameItem pick(List<GameItem> l) => l[rnd.nextInt(l.length)];
    late GameItem answer;
    late List<GameItem> options;
    switch (kind) {
      case QuizKind.hearLetter || QuizKind.nameLetter:
        answer = pick(letters);
        options = pickOptions(
          answer,
          hard ? GamePools.similar(answer, letters) : const [],
          letters,
        );
      case QuizKind.hearSyllable:
        answer = pick(short);
        options = pickOptions(answer, GamePools.similar(answer, short), short);
      case QuizKind.sedde:
        answer = pick(sedde);
        options = pickOptions(
          answer,
          const [],
          [
            ...cezm,
            ...plainSyllables,
          ].where((s) => !s.arabic.contains('ّ')).toList(),
        );
      case QuizKind.cezm:
        answer = pick(cezm);
        options = pickOptions(
          answer,
          const [],
          plainSyllables.where((s) => !s.arabic.contains('ْ')).toList(),
        );
      case QuizKind.tenvin:
        answer = pick(tenvin);
        options = pickOptions(
          answer,
          // En zor çeldirici: aynı harfin tek harekelisi (بَ ↔ بً).
          GamePools.similar(answer, short),
          plainSyllables
              .where(
                (s) => !s.arabic.runes.any((r) => r >= 0x064B && r <= 0x064D),
              )
              .toList(),
        );
      case QuizKind.med:
        answer = pick(med);
        options = pickOptions(answer, const [], short);
      case QuizKind.hearWord:
        answer = pick(words);
        options = pickOptions(answer, GamePools.similar(answer, words), words);
    }
    final prompt = switch (kind) {
      QuizKind.hearLetter => VoiceLines.quizHearLetter,
      QuizKind.nameLetter => VoiceLines.quizNameLetter(answer.letter!),
      QuizKind.hearSyllable => VoiceLines.quizHearSyllable,
      QuizKind.sedde => VoiceLines.quizSedde,
      QuizKind.cezm => VoiceLines.quizCezm,
      QuizKind.tenvin => VoiceLines.quizTenvin,
      QuizKind.med => VoiceLines.quizMed,
      QuizKind.hearWord => VoiceLines.quizHearWord,
    };
    final listen = switch (kind) {
      QuizKind.hearLetter ||
      QuizKind.hearSyllable ||
      QuizKind.hearWord => answer,
      _ => null,
    };
    return QuizQuestion(
      kind: kind,
      prompt: prompt,
      sound: listen,
      options: options,
      correct: options.indexOf(answer),
    );
  }

  if (only != null) {
    return [
      for (var i = 0; i < count; i++) make(only[rnd.nextInt(only.length)]),
    ];
  }
  final order = <QuizKind>[];
  while (order.length < count) {
    order.addAll(List.of(kinds)..shuffle(rnd));
  }
  return order.take(count).map(make).toList();
}

/// Büyük Yarışma: her şeyden karışık sorular, üç can, usta modda süre.
class GrandQuizGame extends ConsumerStatefulWidget {
  const GrandQuizGame({super.key, required this.islandId});
  final String islandId;

  @override
  ConsumerState<GrandQuizGame> createState() => _GrandQuizGameState();
}

class _GrandQuizGameState extends ConsumerState<GrandQuizGame>
    with SingleTickerProviderStateMixin {
  static const _maxLives = 3;

  late final AudioService _audio;
  final _fx = GameFx();
  late final AgeMode _mode;
  final _rnd = math.Random();
  late List<QuizQuestion> _questions;
  late final AnimationController _timer = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 15),
  )..addStatusListener(_onTimer);

  int _index = 0;
  int _lives = _maxLives;
  int _mistakes = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int? _chosen;
  bool _busy = false;
  bool _started = false;

  /// Her soru sorulduğunda artar; eski sorunun gecikmiş sesleri yeni soruya
  /// karışmasın diye.
  int _askGen = 0;
  MascotMood _mood = MascotMood.idle;

  bool get _big => _mode == AgeMode.big;
  QuizQuestion get _q => _questions[_index];
  LevelPlan get _plan =>
      _big ? const LevelPlan([5, 6, 7]) : const LevelPlan([4, 4, 5]);
  int get _level => _plan.levelOf(_index);

  /// Usta modda seviye başına süre.
  Duration get _timeLimit => Duration(seconds: const [15, 12, 9][_level]);

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _mode = ref.read(progressProvider).ageMode;
    _questions = [
      for (var l = 0; l < _plan.sizes.length; l++) ..._buildLevel(l),
    ];
  }

  List<QuizQuestion> _buildLevel(int level) => buildQuiz(
    _rnd,
    count: _plan.sizes[level],
    optionCount: _big || level == 2 ? 4 : 3,
    hard: _big || level == 2,
  );

  /// Canlar bitince yalnızca içinde bulunulan seviye baştan oynanır.
  void _restartLevel() {
    final l = _level;
    final start = _plan.startOf(l);
    final fresh = _buildLevel(l);
    _questions = [
      ..._questions.take(start),
      ...fresh,
      ..._questions.skip(start + fresh.length),
    ];
    _index = start;
    _lives = _maxLives;
    _streak = 0;
  }

  @override
  void dispose() {
    _askGen++;
    _timer.dispose();
    _fx.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  /// Soruyu gösterir: süre hemen başlar, ses arkadan çalar. (Önceden süre
  /// sesin bitmesini bekliyordu; ses gecikince süre donmuş gibi görünüyordu.)
  void _ask() {
    if (!mounted) return;
    final gen = ++_askGen;
    final q = _q;
    if (_big) {
      // Dinleme sorularında sesin okunması için biraz ek süre.
      _timer.duration =
          _timeLimit + Duration(milliseconds: q.sound != null ? 2500 : 1500);
      _timer.forward(from: 0);
    }
    _say(q, gen);
  }

  Future<void> _say(QuizQuestion q, int gen) async {
    await _audio.speakGuide(q.prompt.text, key: q.prompt.key);
    if (!mounted || gen != _askGen) return;
    if (q.sound != null) await q.sound!.play(_audio);
  }

  /// Dinle düğmesi: yalnızca sesi tekrar çalar, süreye dokunmaz.
  void _replay() {
    if (_busy) return;
    final q = _q;
    if (q.sound != null) {
      q.sound!.play(_audio);
    } else {
      _audio.speakGuide(q.prompt.text, key: q.prompt.key);
    }
  }

  void _onTimer(AnimationStatus s) {
    if (s == AnimationStatus.completed && !_busy) _answer(null);
  }

  void _start() {
    if (_started) return;
    setState(() => _started = true);
    _audio.prefetch(
      _questions.where((q) => q.sound != null).map((q) => q.sound!.assetPath),
    );
    _ask();
  }

  Future<void> _answer(int? i) async {
    if (_busy) return;
    _busy = true;
    _askGen++;
    _timer.stop();
    final notifier = ref.read(progressProvider.notifier);
    final ok = i == _q.correct;
    setState(() {
      _chosen = i ?? -1;
      if (ok) {
        _streak++;
        _bestStreak = math.max(_bestStreak, _streak);
        _mood = MascotMood.happy;
      } else {
        _streak = 0;
        _lives--;
        _mistakes++;
        _mood = MascotMood.oops;
      }
    });
    notifier.recordAnswer(correct: ok, unitId: ok ? null : _q.answer.id);
    _audio.playSfx(ok ? Sfx.correct : Sfx.wrong);
    if (ok) _fx.celebrate(streak: _streak);
    if (ok && _streak >= 3) _audio.playSfx(Sfx.star);
    if (!ok) {
      // Doğru cevabı duyur.
      _q.answer.play(_audio);
    }
    await Future<void>.delayed(Duration(milliseconds: ok ? 900 : 1700));
    if (!mounted) return;

    if (_lives <= 0) {
      await _audio.speakGuide(
        VoiceLines.quizOutOfLives.text,
        key: VoiceLines.quizOutOfLives.key,
      );
      if (!mounted) return;
      setState(() {
        _restartLevel();
        _chosen = null;
        _busy = false;
        _mood = MascotMood.idle;
      });
      _ask();
      return;
    }

    if (_index + 1 >= _questions.length) {
      await finishMiniGame(
        context,
        ref,
        islandId: widget.islandId,
        gameId: GamePools.quiz,
        stars: starsForRun(_mistakes, _questions.length),
      );
      return;
    }
    if (_plan.startsLevel(_index + 1)) {
      _audio.playSfx(Sfx.unlock);
      await showLevelUp(context, _level + 2);
      if (!mounted) return;
    }
    setState(() {
      _index++;
      if (_plan.startOf(_level) == _index) _lives = _maxLives;
      _chosen = null;
      _busy = false;
      _mood = MascotMood.idle;
    });
    _ask();
  }

  TileState _stateOf(int i) {
    if (_chosen == null) return TileState.normal;
    if (i == _q.correct) return TileState.correct;
    if (i == _chosen) return TileState.wrong;
    return TileState.faded;
  }

  @override
  Widget build(BuildContext context) {
    return AdventureScaffold(
      fx: _fx,
      title: 'Büyük Yarışma',
      trailing: HeartsRow(lives: _lives, max: _maxLives),
      bottom: Align(
        alignment: Alignment.centerLeft,
        child: MascotGuide(
          message: VoiceLines.quizIntro.text,
          audioKey: VoiceLines.quizIntro.key,
          mood: _mood,
          size: 80,
          onSpoken: () {
            if (!_started && mounted) _start();
          },
        ),
      ),
      body: !_started
          ? Center(
              child: GestureDetector(
                onTap: _start,
                child: const RoundBadge(text: '▶  Başla'),
              ),
            )
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      LevelBadge(
                        level: _level + 1,
                        progress: _index - _plan.startOf(_level) + 1,
                        goal: _plan.sizes[_level],
                      ),
                      const Spacer(),
                      StreakBadge(streak: _streak),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_big)
                    RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _timer,
                        builder: (_, _) => ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: 1 - _timer.value,
                            minHeight: 12,
                            backgroundColor: const Color(0x33FFFFFF),
                            color: _timer.value > 0.7
                                ? AppColors.error
                                : AppColors.goldLight,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.sand,
                      borderRadius: AppRadii.cardRadius,
                      border: Border.all(color: AppColors.woodLight, width: 4),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _q.prompt.text,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.wood,
                            ),
                          ),
                        ),
                        ListenButton(onTap: _replay, size: 54),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: GridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 1.25,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (var i = 0; i < _q.options.length; i++)
                            ArabicChoiceTile(
                              key: ValueKey('q${_index}_$i'),
                              color: AppColors
                                  .vivid[(i * 3 + 1) % AppColors.vivid.length],
                              text: _q.options[i].arabic,
                              semanticLabel: _q.options[i].label,
                              fontSize:
                                  _q.options[i].kind == GameItemKind.letter
                                  ? 60
                                  : 46,
                              state: _stateOf(i),
                              onTap: _chosen == null ? () => _answer(i) : null,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Test için: kavram örneklerine erişim.
List<SyllableExample> debugConceptExamples(String id) =>
    _concept(id).map((i) => i.syllable!).toList();
