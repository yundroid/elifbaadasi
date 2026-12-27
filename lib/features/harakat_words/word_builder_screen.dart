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
import '../../shared/widgets/confetti_overlay.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../../shared/widgets/star_reward_dialog.dart';
import '../../shared/widgets/wooden_button.dart';

/// Bir parçanın kelime içindeki konumuna göre yazılışı (baş/orta/son),
/// bağlantı için tatvil (ـ) eklenir.
String contextualPiece(List<String> pieces, int i) {
  const tatweel = LetterModel.tatweel;
  final joinsPrev = i > 0 && CurriculumRepository.pieceJoinsNext(pieces[i - 1]);
  final joinsNext =
      i < pieces.length - 1 && CurriculumRepository.pieceJoinsNext(pieces[i]);
  return '${joinsPrev ? tatweel : ''}${pieces[i]}${joinsNext ? tatweel : ''}';
}

/// Kelimeler Adası: harf yapbozlarını birleştirerek Kur'an kelimeleri kur.
class WordBuilderScreen extends ConsumerStatefulWidget {
  const WordBuilderScreen({super.key});

  @override
  ConsumerState<WordBuilderScreen> createState() => _WordBuilderScreenState();
}

class _WordBuilderScreenState extends ConsumerState<WordBuilderScreen>
    with SingleTickerProviderStateMixin {
  final _words = CurriculumRepository.words;
  late final AudioService _audio;
  late int _index;

  late List<int> _tray; // karıştırılmış parça indeksleri
  late List<bool> _filled;
  int _mistakes = 0;
  bool _merged = false;
  MascotMood _mood = MascotMood.idle;

  late final AnimationController _merge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  WordModel get _word => _words[_index];

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    final p = ref.read(progressProvider);
    final firstNew = _words.indexWhere((w) => p.starsFor(w.id) == 0);
    _index = firstNew < 0 ? 0 : firstNew;
    _setup();
  }

  @override
  void dispose() {
    _merge.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  void _setup() {
    final n = _word.pieces.length;
    _tray = List.generate(n, (i) => i)..shuffle(math.Random());
    // Zaten sıralı geldiyse bir kez daha karıştır.
    if (n > 1 && List.generate(n, (i) => i).toString() == _tray.toString()) {
      _tray = _tray.reversed.toList();
    }
    _filled = List.filled(n, false);
    _mistakes = 0;
    _merged = false;
    _merge.reset();
  }

  bool _accept(int slot, int piece) {
    // Aynı harekeli parça iki kez geçebilir (وَ...وَ): metne göre karşılaştır.
    return _word.pieces[slot] == _word.pieces[piece] && !_filled[slot];
  }

  Future<void> _drop(int slot, int piece) async {
    if (!_accept(slot, piece)) {
      _audio.playSfx(Sfx.wrong);
      ref
          .read(progressProvider.notifier)
          .recordAnswer(correct: false, unitId: _word.id);
      setState(() {
        _mistakes++;
        _mood = MascotMood.oops;
      });
      return;
    }
    _audio.playSfx(Sfx.pop);
    setState(() {
      _filled[slot] = true;
      _tray.remove(piece);
      _mood = MascotMood.idle;
    });
    if (_filled.every((f) => f)) await _complete();
  }

  Future<void> _complete() async {
    ref.read(progressProvider.notifier).recordAnswer(correct: true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() {
      _merged = true;
      _mood = MascotMood.happy;
    });
    _audio.playSfx(Sfx.correct);
    await _merge.forward();
    _audio.playWord(_word);
    final stars = IslandRules.starsForMistakes(_mistakes);
    final before = ref.read(progressProvider);
    final allBefore = CurriculumRepository.words.every(
      (w) => before.starsFor(w.id) > 0,
    );
    final result = ref
        .read(progressProvider.notifier)
        .recordUnit(_word.id, stars);
    final after = ref.read(progressProvider);
    final allNow = CurriculumRepository.words.every(
      (w) => after.starsFor(w.id) > 0,
    );
    if ((result.islandJustCompleted || (allNow && !allBefore)) && mounted) {
      await showStarReward(
        context,
        stars: 3,
        title: 'Kelime Ustası oldun!',
        subtitle: result.islandJustCompleted
            ? 'Deniz Feneri seni bekliyor!'
            : 'Bütün kelimeleri kurdun. Şimdi ada oyunlarıyla köprüyü aç!',
        bridgeUnlocked: result.islandJustCompleted,
      );
    }
  }

  void _nextWord() {
    if (_index + 1 >= _words.length) {
      context.pop();
      return;
    }
    setState(() {
      _index++;
      _mood = MascotMood.idle;
      _setup();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(progressProvider);
    final mode = p.ageMode;
    final word = _word;
    final n = word.pieces.length;

    return AdventureScaffold(
      title: 'Kelimeler Adası',
      trailing: Text(
        '${_index + 1}/${_words.length}',
        style: const TextStyle(
          color: AppColors.sand,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
      bottom: Align(
        alignment: Alignment.centerLeft,
        child: MascotGuide(
          key: ValueKey('w_${_index}_$_merged'),
          message:
              (_merged ? VoiceLines.wordMeaning(word) : VoiceLines.wordsIntro)
                  .text,
          audioKey:
              (_merged ? VoiceLines.wordMeaning(word) : VoiceLines.wordsIntro)
                  .key,
          mood: _mood,
          size: 80,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Kelime ilerleme taşları
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < _words.length; i++)
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.starsFor(_words[i].id) > 0
                          ? AppColors.success
                          : (i == _index
                                ? AppColors.goldLight
                                : const Color(0x55FFFFFF)),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '$n harfli kelime',
              style: const TextStyle(
                color: AppColors.sand,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 170,
              child: _merged
                  ? AnimatedBuilder(
                      animation: _merge,
                      builder: (_, _) {
                        final t = Curves.elasticOut.transform(_merge.value);
                        return Transform.scale(
                          scale: 0.6 + t * 0.4,
                          child: GestureDetector(
                            onTap: () => _audio.playWord(word),
                            child: WoodenCardWord(word: word),
                          ),
                        );
                      },
                    )
                  : Directionality(
                      textDirection: TextDirection.rtl,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var s = 0; s < n; s++)
                            _Slot(
                              text: contextualPiece(word.pieces, s),
                              filled: _filled[s],
                              hint: mode == AgeMode.little,
                              onAccept: (piece) => _drop(s, piece),
                            ),
                        ],
                      ),
                    ),
            ),
            if (_merged) ...[
              const SizedBox(height: 8),
              if (p.showTransliteration)
                Text(
                  word.reading,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              Text(
                '“${word.meaning}”',
                style: const TextStyle(
                  color: AppColors.sand,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (word.source != null)
                Text(
                  '📖 ${word.source}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.sand,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const SizedBox(height: 8),
              StarRow(stars: IslandRules.starsForMistakes(_mistakes), size: 34),
              const SizedBox(height: 14),
              WoodenButton.green(
                label: _index + 1 >= _words.length
                    ? 'Haritaya Dön'
                    : 'Sonraki Kelime',
                icon: Icons.arrow_forward_rounded,
                onPressed: _nextWord,
              ),
            ] else ...[
              const SizedBox(height: 24),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    for (final piece in _tray)
                      Draggable<int>(
                        data: piece,
                        feedback: Material(
                          color: Colors.transparent,
                          child: _PuzzlePiece(
                            text: word.pieces[piece],
                            lifted: true,
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.25,
                          child: _PuzzlePiece(text: word.pieces[piece]),
                        ),
                        child: GestureDetector(
                          onTap: () => _audio.playSyllable(
                            SyllableExample(
                              id: '${word.id}_$piece',
                              arabic: word.pieces[piece],
                              reading: '',
                            ),
                          ),
                          child: _PuzzlePiece(text: word.pieces[piece]),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class WoodenCardWord extends StatelessWidget {
  const WoodenCardWord({super.key, required this.word});
  final WordModel word;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 28),
    decoration: BoxDecoration(
      color: AppColors.sand,
      borderRadius: AppRadii.cardRadius,
      border: Border.all(color: AppColors.gold, width: 6),
      boxShadow: [
        ...softShadow(AppColors.wood),
        BoxShadow(
          color: AppColors.goldLight.withValues(alpha: 0.6),
          blurRadius: 24,
        ),
      ],
    ),
    child: ArabicText(
      word.arabic,
      fontSize: 80,
      height: 1.9,
      color: AppColors.oceanDeep,
    ),
  );
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.text,
    required this.filled,
    required this.hint,
    required this.onAccept,
  });

  final String text;
  final bool filled;
  final bool hint;
  final ValueChanged<int> onAccept;

  @override
  Widget build(BuildContext context) {
    return DragTarget<int>(
      onWillAcceptWithDetails: (_) => !filled,
      onAcceptWithDetails: (d) => onAccept(d.data),
      builder: (context, candidate, _) {
        final hovering = candidate.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 84,
          height: 130,
          // Dolu kutular birbirine yaklaşıp kelimeyi birleştirir.
          margin: EdgeInsets.symmetric(horizontal: filled ? 0 : 5),
          decoration: BoxDecoration(
            color: filled
                ? AppColors.sand
                : (hovering
                      ? AppColors.goldLight.withValues(alpha: 0.5)
                      : const Color(0x33FFFFFF)),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: filled ? AppColors.success : Colors.white,
              width: 3,
            ),
          ),
          child: Center(
            child: filled
                ? ArabicText(
                    text,
                    fontSize: 54,
                    height: 1.9,
                    color: AppColors.ink,
                  )
                : hint
                ? ArabicText(
                    text,
                    fontSize: 54,
                    height: 1.9,
                    color: const Color(0x55FFFFFF),
                  )
                : const Icon(
                    Icons.add_rounded,
                    color: Colors.white70,
                    size: 36,
                  ),
          ),
        );
      },
    );
  }
}

class _PuzzlePiece extends StatelessWidget {
  const _PuzzlePiece({required this.text, this.lifted = false});
  final String text;
  final bool lifted;

  @override
  Widget build(BuildContext context) => Container(
    width: 84,
    height: 100,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.goldLight, AppColors.gold],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.woodLight, width: 4),
      boxShadow: lifted
          ? const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 16,
                offset: Offset(0, 10),
              ),
            ]
          : softShadow(const Color(0x44000000)),
    ),
    child: Center(child: ArabicText(text, fontSize: 48, height: 1.9)),
  );
}
