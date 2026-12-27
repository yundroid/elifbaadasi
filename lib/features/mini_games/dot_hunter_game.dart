import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/voice_lines.dart';
import '../../models/lesson_unit_model.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../letter_lesson/widgets/dot_placement_board.dart';
import 'mini_games_hub_screen.dart';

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
    _audio.stopVoice();
    super.dispose();
  }

  List<LetterModel> _buildRounds() {
    final island = CurriculumRepository.island(widget.islandId);
    final pool = CurriculumRepository.dotHunterPool(island);
    final rnd = math.Random();
    // Önce noktalı harfleri seç; noktasız ikizler ("nokta koyma!") de olabilir.
    final dotted = pool.where((l) => l.hasDots).toList()..shuffle(rnd);
    final plain = pool.where((l) => !l.hasDots).toList()..shuffle(rnd);
    // Usta mod: daha çok tur ve "nokta koyma!" tuzakları.
    final big = _mode == AgeMode.big;
    final count = big ? 7 : 3;
    final traps = big ? plain.take(2).toList() : const <LetterModel>[];
    final rounds = <LetterModel>[
      ...dotted.take(count - traps.length),
      ...traps,
    ];
    while (rounds.length < count && dotted.isNotEmpty) {
      rounds.add(dotted[rnd.nextInt(dotted.length)]);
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
      setState(() {
        _mistakes++;
        _mood = MascotMood.oops;
      });
      return;
    }
    _busy = true;
    _audio.playSfx(Sfx.correct);
    notifier.recordAnswer(correct: true);
    setState(() => _mood = MascotMood.happy);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;
    if (_round + 1 >= _rounds.length) {
      final stars = IslandRules.starsForMistakes(_mistakes);
      await finishMiniGame(
        context,
        ref,
        islandId: widget.islandId,
        gameId: CurriculumRepository.gameDots,
        stars: stars,
      );
      return;
    }
    setState(() {
      _round++;
      _mood = MascotMood.idle;
      _busy = false;
    });
    _announce();
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    final line = VoiceLines.dotHunter(target);
    return AdventureScaffold(
      title: 'Nokta Avı',
      trailing: Text(
        '${_round + 1} / ${_rounds.length}',
        style: const TextStyle(
          color: AppColors.sand,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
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
                showReference: _mode == AgeMode.little,
                onChecked: _onChecked,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
