import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/game_pools.dart';
import '../../data/voice_lines.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/game_fx.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import 'mini_games_hub_screen.dart';
import 'widgets/game_widgets.dart';

/// Hareke Ustası: heceyi dinle, doğru işareti (üstün, esre, ötre, cezm,
/// şedde) ya da med harfini harekesiz harfin üstüne sürükle.
class HarakatMasterGame extends ConsumerStatefulWidget {
  const HarakatMasterGame({super.key, required this.islandId});
  final String islandId;

  @override
  ConsumerState<HarakatMasterGame> createState() => _HarakatMasterGameState();
}

class _HarakatMasterGameState extends ConsumerState<HarakatMasterGame> {
  static const _extra = [
    MarkOption('ْ', 'Cezm'),
    MarkOption('ِ', 'Esre'),
    MarkOption('ُ', 'Ötre'),
    MarkOption('َ', 'Üstün'),
  ];

  late final AudioService _audio;
  final _fx = GameFx();
  int _fxStreak = 0;
  late final AgeMode _mode;
  late final List<MarkRound> _rounds;
  final _rnd = math.Random();

  int _round = 0;
  int _mistakes = 0;
  MarkOption? _placed;
  final Set<int> _wrong = {};
  late List<MarkOption> _options;
  bool _busy = false;
  MascotMood _mood = MascotMood.idle;

  bool get _big => _mode == AgeMode.big;
  MarkRound get _current => _rounds[_round];
  LevelPlan get _plan =>
      _big ? const LevelPlan([5, 6, 7]) : const LevelPlan([4, 4, 5]);
  int get _level => _plan.levelOf(_round);

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _mode = ref.read(progressProvider).ageMode;
    final all = GamePools.markRoundsFor(
      CurriculumRepository.island(widget.islandId),
    )..shuffle(_rnd);
    _rounds = [for (var i = 0; i < _plan.total; i++) all[i % all.length]];
    _prepareOptions();
    _audio.prefetch(
      all.map((r) => AudioService.syllablePath(r.answer)).toSet(),
    );
    Future.delayed(const Duration(milliseconds: 2600), _announce);
  }

  @override
  void dispose() {
    _fx.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  void _prepareOptions() {
    final opts = List.of(_current.options);
    // İleri seviyelerde bir çeldirici daha (med turları hariç).
    if (_level >= (_big ? 1 : 2) && !opts.first.isLetter) {
      final more = _extra.where((e) => !opts.any((o) => o.mark == e.mark));
      if (more.isNotEmpty) opts.add(more.first);
    }
    _options = opts..shuffle(_rnd);
  }

  MarkOption get _answer => _current.options[_current.correct];

  void _announce() {
    if (!mounted) return;
    _audio.playSyllable(_current.answer);
  }

  Future<void> _place(MarkOption o) async {
    if (_busy) return;
    final notifier = ref.read(progressProvider.notifier);
    if (o.mark == _answer.mark) {
      _busy = true;
      notifier.recordAnswer(correct: true);
      _fx.celebrate(streak: ++_fxStreak);
      setState(() {
        _placed = o;
        _mood = MascotMood.happy;
      });
      _audio.playSfx(Sfx.correct);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      _announce();
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      if (!mounted) return;
      if (_round + 1 >= _rounds.length) {
        await finishMiniGame(
          context,
          ref,
          islandId: widget.islandId,
          gameId: GamePools.marks,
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
        _placed = null;
        _wrong.clear();
        _mood = MascotMood.idle;
        _prepareOptions();
        _busy = false;
      });
      _announce();
    } else {
      _audio.playSfx(Sfx.wrong);
      notifier.recordAnswer(correct: false, unitId: _current.answer.id);
      _fxStreak = 0;
      setState(() {
        _mistakes++;
        _wrong.add(_options.indexOf(o));
        _mood = MascotMood.oops;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _placed == null ? _current.base : _current.compose(_placed!);
    return AdventureScaffold(
      fx: _fx,
      title: 'Hareke Ustası',
      trailing: LevelBadge(
        level: _level + 1,
        progress: _round - _plan.startOf(_level) + 1,
        goal: _plan.sizes[_level],
      ),
      bottom: Row(
        children: [
          Expanded(
            child: MascotGuide(
              message: VoiceLines.marksIntro.text,
              audioKey: VoiceLines.marksIntro.key,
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
            Expanded(
              child: DragTarget<MarkOption>(
                onWillAcceptWithDetails: (_) => !_busy,
                onAcceptWithDetails: (d) => _place(d.data),
                builder: (context, candidates, _) {
                  final hovering = candidates.isNotEmpty;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: _placed != null
                          ? const Color(0xFFD1FAE5)
                          : AppColors.sand,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: _placed != null
                            ? AppColors.success
                            : hovering
                            ? AppColors.gold
                            : AppColors.woodLight,
                        width: hovering ? 8 : 6,
                      ),
                      boxShadow: softShadow(
                        AppColors.wood.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: ArabicText(
                            shown,
                            fontSize: 130,
                            height: 1.9,
                            color: _placed != null
                                ? AppColors.success
                                : AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < _options.length; i++)
                  _MarkTile(
                    option: _options[i],
                    showName: !_big || _level == 0,
                    state: _placed?.mark == _options[i].mark
                        ? TileState.correct
                        : _wrong.contains(i)
                        ? TileState.wrong
                        : TileState.normal,
                    onTap: () => _place(_options[i]),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MarkTile extends StatelessWidget {
  const _MarkTile({
    required this.option,
    required this.showName,
    required this.state,
    required this.onTap,
  });

  final MarkOption option;
  final bool showName;
  final TileState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tile = SizedBox(
      width: 74,
      child: ArabicChoiceTile(
        text: option.display,
        caption: showName ? option.name : null,
        semanticLabel: option.name,
        fontSize: 48,
        state: state,
        onTap: onTap,
      ),
    );
    return Draggable<MarkOption>(
      data: option,
      feedback: Material(
        color: Colors.transparent,
        child: Transform.scale(scale: 1.15, child: tile),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: tile),
      child: tile,
    );
  }
}
