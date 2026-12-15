import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../models/lesson_unit_model.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../../shared/widgets/star_reward_dialog.dart';
import '../../shared/widgets/wooden_button.dart';

/// Harekeler Takımadası dersi (Ada 7, 8, 9): her kavram için tanıtım ve
/// dokun-dinle örnekleri, ardından "dinle ve seç" alıştırması.
class HarakatLessonScreen extends ConsumerStatefulWidget {
  const HarakatLessonScreen({super.key, required this.islandId});
  final String islandId;

  @override
  ConsumerState<HarakatLessonScreen> createState() =>
      _HarakatLessonScreenState();
}

class _HarakatLessonScreenState extends ConsumerState<HarakatLessonScreen> {
  late final HarakatLessonData _lesson =
      CurriculumRepository.harakatLessonForIsland(widget.islandId);
  late final AudioService _audio;
  final _pages = PageController();
  int _page = 0;
  MascotMood _mood = MascotMood.idle;

  int get _pageCount => _lesson.concepts.length + 1;
  bool get _onQuiz => _page == _lesson.concepts.length;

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

  void _goTo(int page) {
    setState(() {
      _page = page;
      _mood = MascotMood.idle;
    });
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  String get _message {
    if (_onQuiz) return 'Şimdi dinle ve doğru heceyi seç!';
    final c = _lesson.concepts[_page];
    return _page == 0
        ? '${_lesson.intro} Bu ${c.name}. ${c.description}'
        : 'Bu ${c.name}. ${c.description}';
  }

  Future<void> _finishQuiz(int mistakes) async {
    final stars = IslandRules.starsForMistakes(mistakes);
    final result = ref
        .read(progressProvider.notifier)
        .recordUnit(_lesson.id, stars);
    await showStarReward(
      context,
      stars: stars,
      title: '${_lesson.title} tamam!',
      bridgeUnlocked: result.islandJustCompleted,
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(progressProvider.select((p) => p.ageMode));
    return AdventureScaffold(
      title: _lesson.title,
      trailing: Text(
        '${_page + 1}/$_pageCount',
        style: const TextStyle(
          color: AppColors.sand,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
      bottom: Align(
        alignment: Alignment.centerLeft,
        child: MascotGuide(
          key: ValueKey('h_$_page'),
          message: _message,
          audioKey: '${_lesson.id}_page_$_page',
          mood: _mood,
          size: 80,
        ),
      ),
      body: PageView(
        controller: _pages,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < _lesson.concepts.length; i++)
            _ConceptPage(
              concept: _lesson.concepts[i],
              mode: mode,
              onNext: () => _goTo(i + 1),
            ),
          _QuizPage(
            quiz: _lesson.quiz,
            onAnswer: (ok, unitHint) {
              ref
                  .read(progressProvider.notifier)
                  .recordAnswer(correct: ok, unitId: ok ? null : _lesson.id);
              setState(() => _mood = ok ? MascotMood.happy : MascotMood.oops);
            },
            onDone: _finishQuiz,
          ),
        ],
      ),
    );
  }
}

class _ConceptPage extends ConsumerStatefulWidget {
  const _ConceptPage({
    required this.concept,
    required this.mode,
    required this.onNext,
  });
  final HarakatConcept concept;
  final AgeMode mode;
  final VoidCallback onNext;

  @override
  ConsumerState<_ConceptPage> createState() => _ConceptPageState();
}

class _ConceptPageState extends ConsumerState<_ConceptPage> {
  final Set<String> _heard = {};

  void _play(SyllableExample e) {
    ref.read(audioServiceProvider).playSyllable(e);
    setState(() => _heard.add(e.id));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.concept;
    final showReading = ref.watch(
      progressProvider.select((p) => p.showTransliteration),
    );
    final enough = _heard.length >= math.min(3, c.examples.length);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // İşaret kartı: kesik daire (◌) üzerinde hareke
          Container(
            width: 170,
            height: 150,
            decoration: BoxDecoration(
              color: AppColors.sand,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: AppColors.woodLight, width: 6),
              boxShadow: softShadow(AppColors.wood.withValues(alpha: 0.6)),
            ),
            child: Center(
              child: ArabicText(
                c.symbol.replaceAll('ـ', '◌'),
                fontSize: 80,
                height: 1.6,
                color: const Color(0xFFDB2777),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            c.name,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              shadows: const [
                Shadow(color: Color(0x88000000), offset: Offset(0, 3)),
              ],
            ),
          ),
          if (!widget.mode.minimalText)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                c.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.sand,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(height: 14),
          if (c.comparePairs.isNotEmpty) ...[
            for (final pair in c.comparePairs)
              _CompareRow(pair: pair, onPlay: _play, showReading: showReading),
            const SizedBox(height: 10),
          ],
          Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final e in c.examples)
                  _SyllableTile(
                    example: e,
                    heard: _heard.contains(e.id),
                    showReading: showReading,
                    onTap: () => _play(e),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          WoodenButton.green(
            label: enough ? 'Devam' : 'Örneklere dokun',
            icon: enough
                ? Icons.arrow_forward_rounded
                : Icons.touch_app_rounded,
            onPressed: enough ? widget.onNext : null,
          ),
        ],
      ),
    );
  }
}

class _SyllableTile extends StatelessWidget {
  const _SyllableTile({
    required this.example,
    required this.heard,
    required this.showReading,
    required this.onTap,
  });

  final SyllableExample example;
  final bool heard;
  final bool showReading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: example.reading,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 96,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: heard ? const Color(0xFFFCE7F3) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: heard ? const Color(0xFFDB2777) : AppColors.woodLight,
              width: 3,
            ),
            boxShadow: softShadow(const Color(0x33000000)),
          ),
          child: Column(
            children: [
              ArabicText(example.arabic, fontSize: 40, height: 1.8),
              if (showReading)
                Text(
                  example.reading,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kısa ↔ uzun veya ayrı ↔ bağlı karşılaştırması; uzunluk çubuğu sesin
/// süresini görselleştirir.
class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.pair,
    required this.onPlay,
    required this.showReading,
  });
  final ComparePair pair;
  final ValueChanged<SyllableExample> onPlay;
  final bool showReading;

  @override
  Widget build(BuildContext context) {
    Widget side(SyllableExample e, double barFactor) => Expanded(
      child: GestureDetector(
        onTap: () => onPlay(e),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.woodLight, width: 3),
          ),
          child: Column(
            children: [
              ArabicText(e.arabic, fontSize: 38, height: 1.8),
              if (showReading)
                Text(
                  e.reading,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              const SizedBox(height: 4),
              FractionallySizedBox(
                widthFactor: barFactor,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final longer = pair.second.arabic.length > pair.first.arabic.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              children: [
                side(pair.first, longer ? 0.35 : 0.6),
                const Icon(
                  Icons.compare_arrows_rounded,
                  color: Colors.white,
                  size: 32,
                ),
                side(pair.second, longer ? 0.9 : 0.6),
              ],
            ),
          ),
          if (pair.note != null)
            ArabicText(
              pair.note!,
              fontSize: 26,
              height: 1.8,
              color: Colors.white,
            ),
        ],
      ),
    );
  }
}

class _QuizPage extends ConsumerStatefulWidget {
  const _QuizPage({
    required this.quiz,
    required this.onAnswer,
    required this.onDone,
  });
  final List<HarakatQuiz> quiz;
  final void Function(bool correct, String? unit) onAnswer;
  final ValueChanged<int> onDone;

  @override
  ConsumerState<_QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends ConsumerState<_QuizPage> {
  int _index = 0;
  int _mistakes = 0;
  final Set<String> _wrong = {};
  bool _solved = false;
  bool _started = false;

  HarakatQuiz get _q => widget.quiz[_index];

  void _play() {
    _started = true;
    ref.read(audioServiceProvider).playSyllable(_q.answer);
  }

  Future<void> _pick(String option) async {
    if (_solved || _wrong.contains(option)) return;
    final audio = ref.read(audioServiceProvider);
    if (!_started) _play();
    if (option == _q.answer.arabic) {
      audio.playSfx(Sfx.correct);
      widget.onAnswer(true, null);
      setState(() => _solved = true);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      if (_index + 1 >= widget.quiz.length) {
        widget.onDone(_mistakes);
      } else {
        setState(() {
          _index++;
          _solved = false;
          _wrong.clear();
        });
        _play();
      }
    } else {
      audio.playSfx(Sfx.wrong);
      widget.onAnswer(false, null);
      setState(() {
        _wrong.add(option);
        _mistakes++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final showReading = ref.watch(
      progressProvider.select((p) => p.showTransliteration),
    );
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Soru ${_index + 1} / ${widget.quiz.length}',
            style: const TextStyle(
              color: AppColors.sand,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          WoodenButton(
            icon: Icons.volume_up_rounded,
            label: 'Dinle',
            onPressed: _play,
            fontSize: 26,
          ),
          const SizedBox(height: 28),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final o in _q.options)
                  GestureDetector(
                    onTap: () => _pick(o),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 110,
                      height: 120,
                      decoration: BoxDecoration(
                        color: _solved && o == _q.answer.arabic
                            ? const Color(0xFFD1FAE5)
                            : _wrong.contains(o)
                            ? const Color(0xFFFEE2E2)
                            : Colors.white,
                        borderRadius: AppRadii.cardRadius,
                        border: Border.all(
                          color: _solved && o == _q.answer.arabic
                              ? AppColors.success
                              : AppColors.woodLight,
                          width: 4,
                        ),
                        boxShadow: softShadow(const Color(0x44000000)),
                      ),
                      child: Center(
                        child: ArabicText(o, fontSize: 50, height: 1.8),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_solved && showReading) ...[
            const SizedBox(height: 16),
            Text(
              _q.answer.reading,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
