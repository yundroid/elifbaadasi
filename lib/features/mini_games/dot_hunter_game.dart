import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../data/curriculum_data.dart';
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
  const DotHunterGame({super.key, required this.islandId});
  final String islandId;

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
    _rounds = _buildRounds();
    Future.delayed(const Duration(milliseconds: 3000), _announce);
  }

  @override
  void dispose() {
    _fx.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  /// Seviye başına tur sayısı.
  List<int> get _levelSizes =>
      _mode == AgeMode.big ? const [4, 5, 6] : const [3, 3, 4];

  /// Bir seviyedeki "nokta koyma!" tuzakları.
  int _trapsFor(int level) =>
      _mode == AgeMode.big ? level : (level == 2 ? 1 : 0);

  int get _level {
    var acc = 0;
    for (var l = 0; l < _levelSizes.length; l++) {
      acc += _levelSizes[l];
      if (_round < acc) return l;
    }
    return _levelSizes.length - 1;
  }

  int get _levelStart => _levelSizes.take(_level).fold(0, (a, b) => a + b);

  List<LetterModel> _buildRounds() {
    final island = CurriculumRepository.island(widget.islandId);
    final pool = CurriculumRepository.dotHunterPool(island);
    final rnd = math.Random();
    final dotted = pool.where((l) => l.hasDots).toList();
    final plain = pool.where((l) => !l.hasDots).toList();
    final rounds = <LetterModel>[];
    for (var level = 0; level < _levelSizes.length; level++) {
      final count = _levelSizes[level];
      final traps = plain.isEmpty ? 0 : _trapsFor(level);
      final levelRounds = <LetterModel>[
        for (var k = 0; k < traps; k++) plain[rnd.nextInt(plain.length)],
      ];
      final shuffled = List.of(dotted)..shuffle(rnd);
      for (var k = 0; levelRounds.length < count && dotted.isNotEmpty; k++) {
        levelRounds.add(shuffled[k % shuffled.length]);
      }
      rounds.addAll(levelRounds..shuffle(rnd));
    }
    return rounds;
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
      await finishMiniGame(
        context,
        ref,
        islandId: widget.islandId,
        gameId: CurriculumRepository.gameDots,
        stars: stars,
      );
      return;
    }
    final levelBefore = _level;
    setState(() {
      _round++;
      _mood = MascotMood.idle;
    });
    if (_level != levelBefore) {
      _audio.playSfx(Sfx.unlock);
      await showLevelUp(context, _level + 1);
      if (!mounted) return;
    }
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
        level: _level + 1,
        progress: _round - _levelStart + 1,
        goal: _levelSizes[_level],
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
                showReference: _mode == AgeMode.little && _level < 2,
                onChecked: _onChecked,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
