import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../data/curriculum_data.dart';
import '../../data/game_levels.dart';
import '../../data/game_pools.dart';
import '../../data/voice_lines.dart';
import '../../models/lesson_unit_model.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/game_fx.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../letter_lesson/widgets/dot_placement_board.dart';
import 'mini_games_hub_screen.dart';
import 'widgets/game_widgets.dart';

/// İkiz Harfler ve Nokta Avı: noktasız gövdeye (ٮ, ح, د...) istenen harfe göre
/// doğru sayıda noktayı doğru yere yerleştir.
class DotHunterGame extends ConsumerStatefulWidget {
  const DotHunterGame({super.key, required this.islandId, this.level = 1});
  final String islandId;
  final int level;

  @override
  ConsumerState<DotHunterGame> createState() => _DotHunterGameState();
}

class _DotHunterGameState extends ConsumerState<DotHunterGame> {
  late final AudioService _audio;
  final _fx = GameFx();
  int _fxStreak = 0;
  late final AgeMode _mode;
  late final List<LetterModel> _rounds;
  int _round = 0;
  int _mistakes = 0;
  MascotMood _mood = MascotMood.idle;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _mode = ref.read(progressProvider).ageMode;
    _tune = LevelTuning(widget.level, _mode);
    _rounds = _buildRounds();
    Future.delayed(const Duration(milliseconds: 3000), _announce);
  }

  @override
  void dispose() {
    _fx.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  late final LevelTuning _tune;

  int get _roundCount =>
      _mode == AgeMode.big ? _tune.lerpInt(5, 12) : _tune.lerpInt(3, 9);

  /// "Nokta koyma!" tuzakları seviyeyle artar.
  int get _traps => _mode == AgeMode.big
      ? _tune.lerpInt(1, 4)
      : (_tune.from(0.3) ? _tune.lerpInt(0, 3) : 0);

  List<LetterModel> _buildRounds() {
    final island = CurriculumRepository.island(widget.islandId);
    // İleri seviyelerde önceki adaların noktalı harfleri de gelir.
    final pool = {
      ...CurriculumRepository.dotHunterPool(island),
      if (_tune.from(0.45))
        for (final i in CurriculumRepository.islands)
          if (i.section == island.section && i.index < island.index)
            ...CurriculumRepository.dotHunterPool(i),
    }.toList();
    final rnd = math.Random();
    final dotted = pool.where((l) => l.hasDots).toList()..shuffle(rnd);
    final plain = pool.where((l) => !l.hasDots).toList();
    final traps = plain.isEmpty ? 0 : _traps;
    final rounds = <LetterModel>[
      for (var k = 0; k < traps; k++) plain[rnd.nextInt(plain.length)],
    ];
    for (var k = 0; rounds.length < _roundCount && dotted.isNotEmpty; k++) {
      rounds.add(dotted[k % dotted.length]);
    }
    return rounds..shuffle(rnd);
  }

  LetterModel get _target => _rounds[_round];

  void _announce() {
    if (!mounted) return;
    _audio.playLetter(_target);
  }

  Future<void> _onChecked(bool ok) async {
    if (_busy) return;
    final notifier = ref.read(progressProvider.notifier);
    if (!ok) {
      _audio.playSfx(Sfx.wrong);
      notifier.recordAnswer(correct: false, unitId: _target.id);
      _fxStreak = 0;
      setState(() {
        _mistakes++;
        _mood = MascotMood.oops;
      });
      return;
    }
    _busy = true;
    _audio.playSfx(Sfx.correct);
    notifier.recordAnswer(correct: true);
    _fx.celebrate(streak: ++_fxStreak);
    setState(() => _mood = MascotMood.happy);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;
    if (_round + 1 >= _rounds.length) {
      final stars = starsForRun(_mistakes, _rounds.length);
      await finishGameLevel(
        context,
        ref,
        islandId: widget.islandId,
        gameId: GamePools.dots,
        level: widget.level,
        stars: stars,
      );
      return;
    }
    setState(() {
      _round++;
      _mood = MascotMood.idle;
    });
    _busy = false;
    _announce();
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    final line = VoiceLines.dotHunter(target);
    return AdventureScaffold(
      fx: _fx,
      title: 'Nokta Avı',
      trailing: LevelBadge(
        level: widget.level,
        progress: _round + 1,
        goal: _rounds.length,
      ),
      bottom: Row(
        children: [
          Expanded(
            child: MascotGuide(
              key: ValueKey(_round),
              message: line.text,
              audioKey: line.key,
              autoSpeak: _round == 0,
              mood: _mood,
              size: 80,
            ),
          ),
          RoundWoodIcon(
            icon: Icons.volume_up_rounded,
            semanticLabel: 'Harfi tekrar dinle',
            size: 60,
            onTap: _announce,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (_mode == AgeMode.big)
              Text(
                target.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
            Expanded(
              child: DotPlacementBoard(
                key: ValueKey('board_$_round'),
                target: target,
                showReference: _mode == AgeMode.little && !_tune.from(0.5),
                onChecked: _onChecked,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
