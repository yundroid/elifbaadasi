import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/voice_lines.dart';
import '../../models/lesson_unit_model.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../../shared/widgets/star_reward_dialog.dart';
import '../../shared/widgets/wooden_button.dart';
import 'widgets/dot_placement_board.dart';
import 'widgets/letter_cartoon.dart';
import 'widgets/letter_tracing_canvas.dart';

/// Tekil harf öğrenme akışı: Keşfet → Çiz → Nokta/Parça → Hızlı Seçim.
class LetterLessonScreen extends ConsumerStatefulWidget {
  const LetterLessonScreen({super.key, required this.letterId});
  final String letterId;

  @override
  ConsumerState<LetterLessonScreen> createState() => _LetterLessonScreenState();
}

class _LetterLessonScreenState extends ConsumerState<LetterLessonScreen> {
  final _pages = PageController();
  int _step = 0;
  int _mistakes = 0;
  MascotMood _mood = MascotMood.idle;

  /// Ders, harfin kendini tanıttığı çizgi filmle başlar.
  bool _cartoon = true;

  late final LetterModel _letter = CurriculumRepository.letter(widget.letterId);
  late final AudioService _audio;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
  }

  @override
  void dispose() {
    _pages.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  VoiceLine get _line => VoiceLines.lessonStep(_letter, _step);

  void _next() {
    if (_step >= 3) return;
    setState(() {
      _step++;
      _mood = MascotMood.idle;
    });
    _pages.animateToPage(
      _step,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  void _correct({bool advance = true}) {
    final audio = ref.read(audioServiceProvider);
    audio.playSfx(Sfx.correct);
    ref.read(progressProvider.notifier).recordAnswer(correct: true);
    setState(() => _mood = MascotMood.happy);
    if (advance) {
      final fast = ref.read(progressProvider).ageMode == AgeMode.big;
      Future.delayed(Duration(milliseconds: fast ? 700 : 1400), () {
        if (mounted) _next();
      });
    }
  }

  void _wrong() {
    ref.read(audioServiceProvider).playSfx(Sfx.wrong);
    ref
        .read(progressProvider.notifier)
        .recordAnswer(correct: false, unitId: _letter.id);
    setState(() {
      _mistakes++;
      _mood = MascotMood.oops;
    });
  }

  Future<void> _finish() async {
    final stars = IslandRules.starsForMistakes(_mistakes);
    final result = ref
        .read(progressProvider.notifier)
        .recordUnit(_letter.id, stars);
    await showStarReward(
      context,
      stars: stars,
      title: '${_letter.name} harfini öğrendin!',
      bridgeUnlocked: result.islandJustCompleted,
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(progressProvider.select((p) => p.ageMode));

    return AdventureScaffold(
      title: '${_letter.name} Harfi',
      trailing: _StepDots(step: _step),
      // Çizgi film sırasında harf konuşur; rehber sonra devreye girer.
      bottom: _cartoon
          ? null
          : Align(
              alignment: Alignment.centerLeft,
              child: MascotGuide(
                key: ValueKey('guide_$_step'),
                message: _line.text,
                audioKey: _line.key,
                mood: _mood,
              ),
            ),
      body: _cartoon
          ? LetterCartoon(
              letter: _letter,
              onDone: () => setState(() => _cartoon = false),
            )
          : PageView(
              controller: _pages,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _DiscoverStep(letter: _letter, mode: mode, onNext: _next),
                _TraceStep(
                  letter: _letter,
                  mode: mode,
                  onComplete: () => _correct(),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: _letter.hasDots
                      ? DotPlacementBoard(
                          target: _letter,
                          showReference: true,
                          onChecked: (ok) => ok ? _correct() : _wrong(),
                        )
                      : ShadowMatchBoard(
                          target: _letter,
                          distractor: _distractorFor(_letter),
                          onChecked: (ok) => ok ? _correct() : _wrong(),
                        ),
                ),
                _QuickPickStep(
                  letter: _letter,
                  onCorrect: () async {
                    _correct(advance: false);
                    await Future<void>.delayed(
                      const Duration(milliseconds: 600),
                    );
                    if (mounted) unawaited(_finish());
                  },
                  onWrong: _wrong,
                ),
              ],
            ),
    );
  }

  static LetterModel _distractorFor(LetterModel l) {
    final twins = l.twinIds.map(CurriculumRepository.letter).toList();
    if (twins.isNotEmpty) return twins.first;
    final island = CurriculumRepository.islandOfLetter(l.id);
    final others = CurriculumRepository.lettersOf(island)
        .where((x) => x.id != l.id)
        .toList();
    return others[math.Random().nextInt(others.length)];
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < 4; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == step ? 22 : 12,
          height: 12,
          decoration: BoxDecoration(
            color: i < step
                ? AppColors.success
                : i == step
                ? AppColors.goldLight
                : const Color(0x55FFFFFF),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
    ],
  );
}

// -----------------------------------------------------------------------------
// Adım 1 – Keşfet & Dinle
// -----------------------------------------------------------------------------

class _DiscoverStep extends ConsumerStatefulWidget {
  const _DiscoverStep({
    required this.letter,
    required this.mode,
    required this.onNext,
  });
  final LetterModel letter;
  final AgeMode mode;
  final VoidCallback onNext;

  @override
  ConsumerState<_DiscoverStep> createState() => _DiscoverStepState();
}

class _DiscoverStepState extends ConsumerState<_DiscoverStep>
    with TickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);
  bool _tapped = false;

  @override
  void dispose() {
    _bounce.dispose();
    _glow.dispose();
    super.dispose();
  }

  void _tap() {
    _bounce.forward(from: 0);
    ref.read(audioServiceProvider).playLetter(widget.letter);
    setState(() => _tapped = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.letter;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          GestureDetector(
            onTap: _tap,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: Listenable.merge([_bounce, _glow]),
                builder: (_, _) {
                  final t = _bounce.value;
                  final jump = math.sin(t * math.pi) * 30 * (1 - t * 0.5);
                  final squash = 1 + math.sin(t * math.pi * 2) * 0.06;
                  return Transform.translate(
                    offset: Offset(0, -jump),
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateX(-0.12)
                        ..rotateY(math.sin(_glow.value * math.pi) * 0.08)
                        ..scaleByDouble(squash, 2 - squash, 1, 1),
                      child: _Letter3DCard(letter: l, glow: _glow.value),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.name,
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: Colors.white,
              shadows: const [
                Shadow(color: Color(0x88000000), offset: Offset(0, 3)),
              ],
            ),
          ),
          if (!widget.mode.minimalText)
            Text(
              '${l.sound} · ${l.hint}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.sand,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          const SizedBox(height: 10),
          RepaintBoundary(
            child: _DotHintChip(letter: l, glow: _glow),
          ),
          if (widget.mode == AgeMode.big) ...[
            const SizedBox(height: 12),
            _FormsRow(letter: l),
          ],
          const SizedBox(height: 18),
          WoodenButton.green(
            label: 'Devam',
            icon: Icons.arrow_forward_rounded,
            onPressed: _tapped ? widget.onNext : null,
          ),
        ],
      ),
    );
  }
}

class _Letter3DCard extends StatelessWidget {
  const _Letter3DCard({required this.letter, required this.glow});
  final LetterModel letter;
  final double glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,
      height: 230,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(36),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFBEB), AppColors.sandDark],
        ),
        border: Border.all(color: AppColors.woodLight, width: 8),
        boxShadow: [
          // Katmanlı "3D" kalınlık
          for (var i = 1; i <= 6; i++)
            BoxShadow(
              color: Color.lerp(AppColors.woodLight, AppColors.wood, i / 6)!,
              offset: Offset(0, i * 2.0),
            ),
          BoxShadow(
            color: AppColors.goldLight.withValues(alpha: 0.3 + glow * 0.3),
            blurRadius: 30,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Center(
        child: ArabicText(
          letter.arabic,
          fontSize: 140,
          height: 1.5,
          fontWeight: FontWeight.w700,
          color: AppColors.oceanDeep,
          shadows: const [
            Shadow(color: Color(0xFF0B5563), offset: Offset(0, 4)),
            Shadow(
              color: Color(0x44000000),
              offset: Offset(0, 10),
              blurRadius: 10,
            ),
          ],
        ),
      ),
    );
  }
}

/// Görsel hafıza ipucu: noktaların sayısı ve yeri parlayan noktalarla.
class _DotHintChip extends StatelessWidget {
  const _DotHintChip({required this.letter, required this.glow});
  final LetterModel letter;
  final Animation<double> glow;

  @override
  Widget build(BuildContext context) {
    if (!letter.hasDots) {
      return const _Chip(
        child: Text(
          'Noktası yok',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      );
    }
    final dots = AnimatedBuilder(
      animation: glow,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < letter.dotCount; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.ink,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.goldLight.withValues(alpha: glow.value),
                    blurRadius: 10,
                    spreadRadius: 3,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    return _Chip(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${letter.dotCount} nokta ',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          Icon(switch (letter.dotZone) {
            DotZone.above => Icons.arrow_upward_rounded,
            DotZone.below => Icons.arrow_downward_rounded,
            _ => Icons.center_focus_strong_rounded,
          }, color: AppColors.oceanDeep),
          Text(
            ' ${letter.dotZone.label}  ',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          dots,
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.sand,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.woodLight, width: 3),
    ),
    child: child,
  );
}

/// Harfin baş / orta / son / yalın yazılışları.
class _FormsRow extends StatelessWidget {
  const _FormsRow({required this.letter});
  final LetterModel letter;

  @override
  Widget build(BuildContext context) {
    final forms = [
      ('Yalın', letter.isolatedForm),
      ('Başta', letter.initialForm),
      ('Ortada', letter.medialForm),
      ('Sonda', letter.finalForm),
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final (label, form) in forms)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.woodLight, width: 2),
              ),
              child: Column(
                children: [
                  ArabicText(form, fontSize: 34, height: 1.6),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Adım 2 – Parmağınla Çiz
// -----------------------------------------------------------------------------

class _TraceStep extends StatefulWidget {
  const _TraceStep({
    required this.letter,
    required this.mode,
    required this.onComplete,
  });
  final LetterModel letter;
  final AgeMode mode;
  final VoidCallback onComplete;

  @override
  State<_TraceStep> createState() => _TraceStepState();
}

class _TraceStepState extends State<_TraceStep> {
  final _canvas = GlobalKey<LetterTracingCanvasState>();
  double _progress = 0;
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: (_progress / widget.mode.tracingThreshold).clamp(
                      0.0,
                      1.0,
                    ),
                    minHeight: 16,
                    backgroundColor: const Color(0x55FFFFFF),
                    valueColor: AlwaysStoppedAnimation(
                      _done ? AppColors.success : AppColors.goldLight,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              RoundWoodIcon(
                icon: Icons.refresh_rounded,
                semanticLabel: 'Temizle',
                onTap: _done
                    ? null
                    : () {
                        _canvas.currentState?.clear();
                      },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LetterTracingCanvas(
              key: _canvas,
              letter: widget.letter,
              threshold: widget.mode.tracingThreshold,
              tolerance: widget.mode.tracingTolerance,
              onProgress: (p) => setState(() => _progress = p),
              onComplete: () {
                setState(() => _done = true);
                widget.onComplete();
              },
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Adım 4 – Hızlı Seçim
// -----------------------------------------------------------------------------

class _QuickPickStep extends ConsumerStatefulWidget {
  const _QuickPickStep({
    required this.letter,
    required this.onCorrect,
    required this.onWrong,
  });
  final LetterModel letter;
  final VoidCallback onCorrect;
  final VoidCallback onWrong;

  @override
  ConsumerState<_QuickPickStep> createState() => _QuickPickStepState();
}

class _QuickPickStepState extends ConsumerState<_QuickPickStep> {
  late final List<LetterModel> _options = _buildOptions();
  final Set<String> _wrong = {};
  bool _solved = false;

  List<LetterModel> _buildOptions() {
    final l = widget.letter;
    final rnd = math.Random();
    final pool = <LetterModel>[
      ...l.twinIds.map(CurriculumRepository.letter),
      ...CurriculumRepository.lettersUpTo(
        CurriculumRepository.islandOfLetter(l.id),
      ).where((x) => !l.twinIds.contains(x.id)).toList()..shuffle(rnd),
    ].where((x) => x.id != l.id).toList();
    final distractors = pool.take(2).toList();
    return [l, ...distractors]..shuffle(rnd);
  }

  Future<void> _ask() =>
      ref.read(audioServiceProvider).playLetter(widget.letter);

  @override
  void initState() {
    super.initState();
    // Baykuş yönergesinden sonra harfin sesini çal.
    ref.read(audioServiceProvider).afterIntro(() {
      if (mounted) _ask();
    });
  }

  void _pick(LetterModel l) {
    if (_solved || _wrong.contains(l.id)) return;
    if (l.id == widget.letter.id) {
      setState(() => _solved = true);
      widget.onCorrect();
    } else {
      setState(() => _wrong.add(l.id));
      widget.onWrong();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          WoodenButton(
            icon: Icons.volume_up_rounded,
            label: 'Tekrar Dinle',
            onPressed: _ask,
          ),
          const SizedBox(height: 28),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final o in _options)
                  _Stone(
                    letter: o,
                    state: _solved && o.id == widget.letter.id
                        ? _StoneState.correct
                        : _wrong.contains(o.id)
                        ? _StoneState.wrong
                        : _StoneState.idle,
                    onTap: () => _pick(o),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _StoneState { idle, correct, wrong }

class _Stone extends StatelessWidget {
  const _Stone({
    required this.letter,
    required this.state,
    required this.onTap,
  });
  final LetterModel letter;
  final _StoneState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = switch (state) {
      _StoneState.correct => const [Color(0xFF6EE7B7), AppColors.success],
      _StoneState.wrong => const [Color(0xFFFCA5A5), Color(0xFF94A3B8)],
      _StoneState.idle => const [Color(0xFFE2E8F0), Color(0xFF94A3B8)],
    };
    return Semantics(
      button: true,
      label: '${letter.name} taşı',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: state == _StoneState.correct
              ? 1.15
              : (state == _StoneState.wrong ? 0.9 : 1),
          duration: const Duration(milliseconds: 250),
          child: Container(
            width: 100,
            height: 92,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
              borderRadius: const BorderRadius.all(Radius.elliptical(56, 46)),
              boxShadow: const [
                BoxShadow(color: Color(0xFF475569), offset: Offset(0, 6)),
                BoxShadow(
                  color: Color(0x44000000),
                  offset: Offset(0, 12),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Center(
              child: ArabicText(letter.arabic, fontSize: 52, height: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}
