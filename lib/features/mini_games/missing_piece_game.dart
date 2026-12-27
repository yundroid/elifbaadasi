import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/game_pools.dart';
import '../../data/voice_lines.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/game_fx.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import 'mini_games_hub_screen.dart';
import 'widgets/game_widgets.dart';

/// Eksik Parça: kelimeyi dinle, boş kutuya doğru harf parçasını koy.
/// Çeldiriciler aynı harfin başka harekeli hâlleridir (كَ / كِ / كُ / كْ).
class MissingPieceGame extends ConsumerStatefulWidget {
  const MissingPieceGame({super.key, required this.islandId});
  final String islandId;

  @override
  ConsumerState<MissingPieceGame> createState() => _MissingPieceGameState();
}

class _MissingPieceGameState extends ConsumerState<MissingPieceGame> {
  late final AudioService _audio;
  final _fx = GameFx();
  int _fxStreak = 0;
  late final AgeMode _mode;
  late final List<MissingRound> _rounds;

  int _round = 0;
  int _mistakes = 0;
  bool _solved = false;
  final Set<int> _wrong = {};
  MascotMood _mood = MascotMood.idle;

  bool get _big => _mode == AgeMode.big;
  MissingRound get _current => _rounds[_round];
  LevelPlan get _plan =>
      _big ? const LevelPlan([4, 5, 6]) : const LevelPlan([3, 4, 4]);
  int get _level => _plan.levelOf(_round);

  /// Seviye başına seçenek sayısı.
  List<int> get _optionCounts => _big ? const [3, 4, 4] : const [3, 3, 4];

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _mode = ref.read(progressProvider).ageMode;
    final rnd = math.Random();
    _rounds = [
      for (var l = 0; l < _plan.sizes.length; l++)
        ...GamePools.missingRounds(
          rnd,
          count: _plan.sizes[l],
          optionCount: _optionCounts[l],
        ),
    ];
    _audio.prefetch(_rounds.map((r) => AudioService.wordPath(r.word)).toSet());
    Future.delayed(const Duration(milliseconds: 2600), _announce);
  }

  @override
  void dispose() {
    _fx.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  void _announce() {
    if (!mounted) return;
    _audio.playWord(_current.word);
  }

  Future<void> _choose(int i) async {
    if (_solved) return;
    final notifier = ref.read(progressProvider.notifier);
    if (_current.options[i] != _current.answer) {
      _audio.playSfx(Sfx.wrong);
      notifier.recordAnswer(correct: false, unitId: _current.word.id);
      _fxStreak = 0;
      setState(() {
        _wrong.add(i);
        _mistakes++;
        _mood = MascotMood.oops;
      });
      return;
    }
    notifier.recordAnswer(correct: true);
    _fx.celebrate(streak: ++_fxStreak);
    setState(() {
      _solved = true;
      _mood = MascotMood.happy;
    });
    _audio.playSfx(Sfx.correct);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _announce();
    await Future<void>.delayed(Duration(milliseconds: _big ? 2200 : 1600));
    if (!mounted) return;
    if (_round + 1 >= _rounds.length) {
      await finishMiniGame(
        context,
        ref,
        islandId: widget.islandId,
        gameId: GamePools.missing,
        stars: starsForRun(_mistakes, _rounds.length),
      );
      return;
    }
    if (_plan.startsLevel(_round + 1)) {
      _audio.playSfx(Sfx.unlock);
      await showLevelUp(context, _level + 2);
      if (!mounted) return;
    }
    setState(() {
      _round++;
      _solved = false;
      _wrong.clear();
      _mood = MascotMood.idle;
    });
    _announce();
  }

  @override
  Widget build(BuildContext context) {
    final r = _current;
    return AdventureScaffold(
      fx: _fx,
      title: 'Eksik Parça',
      trailing: LevelBadge(
        level: _level + 1,
        progress: _round - _plan.startOf(_level) + 1,
        goal: _plan.sizes[_level],
      ),
      bottom: Row(
        children: [
          Expanded(
            child: MascotGuide(
              message: VoiceLines.missingIntro.text,
              audioKey: VoiceLines.missingIntro.key,
              mood: _mood,
              size: 80,
            ),
          ),
          ListenButton(onTap: _announce),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Spacer(),
            // Kelime: sağdan sola parçalar, biri boş.
            Directionality(
              textDirection: TextDirection.rtl,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < r.word.pieces.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: i == r.blank
                          ? _Slot(
                              filled: _solved ? r.answer : null,
                              onDrop: (text) =>
                                  _choose(r.options.indexOf(text)),
                            )
                          : _Piece(text: r.word.pieces[i]),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AnimatedOpacity(
              opacity: _solved ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              child: Column(
                children: [
                  ArabicText(
                    r.word.arabic,
                    fontSize: 56,
                    height: 1.8,
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Color(0x66000000), offset: Offset(0, 2)),
                    ],
                  ),
                  Text(
                    '${r.word.reading} · ${r.word.meaning}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < r.options.length; i++)
                    Draggable<String>(
                      data: r.options[i],
                      maxSimultaneousDrags: _solved || _wrong.contains(i)
                          ? 0
                          : 1,
                      feedback: Material(
                        color: Colors.transparent,
                        child: _option(i, TileState.normal),
                      ),
                      childWhenDragging: Opacity(
                        opacity: 0.3,
                        child: _option(i, TileState.normal),
                      ),
                      child: _option(
                        i,
                        _solved && r.options[i] == r.answer
                            ? TileState.correct
                            : _wrong.contains(i)
                            ? TileState.wrong
                            : TileState.normal,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _option(int i, TileState state) => SizedBox(
    width: 84,
    child: ArabicChoiceTile(
      text: _current.options[i],
      fontSize: 50,
      state: state,
      onTap: () => _choose(i),
    ),
  );
}

class _Piece extends StatelessWidget {
  const _Piece({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: 78,
    height: 96,
    decoration: BoxDecoration(
      color: AppColors.sand,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.woodLight, width: 4),
    ),
    child: Center(child: ArabicText(text, fontSize: 48, height: 1.7)),
  );
}

class _Slot extends StatelessWidget {
  const _Slot({required this.filled, required this.onDrop});
  final String? filled;
  final ValueChanged<String> onDrop;

  @override
  Widget build(BuildContext context) => DragTarget<String>(
    onWillAcceptWithDetails: (_) => filled == null,
    onAcceptWithDetails: (d) => onDrop(d.data),
    builder: (context, candidates, _) => AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 78,
      height: 96,
      decoration: BoxDecoration(
        color: filled != null
            ? const Color(0xFFD1FAE5)
            : Colors.white.withValues(alpha: candidates.isEmpty ? 0.35 : 0.7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: filled != null ? AppColors.success : AppColors.gold,
          width: 4,
        ),
      ),
      child: Center(
        child: filled != null
            ? ArabicText(filled!, fontSize: 48, height: 1.7)
            : const Text(
                '?',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
      ),
    ),
  );
}
