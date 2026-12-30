import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../shared/widgets/guide_characters.dart';
import '../../models/surah_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/star_reward_dialog.dart';
import 'read_aloud_sheet.dart';

/// Deniz Feneri: namaz sureleri ve dualar. Ayet ayet dinleme, tekrar (loop),
/// karaoke vurgusu, Türkçe okunuş ve kısa meal.
class SurahPlayerScreen extends ConsumerStatefulWidget {
  const SurahPlayerScreen({super.key, this.initialSurahId});
  final String? initialSurahId;

  @override
  ConsumerState<SurahPlayerScreen> createState() => _SurahPlayerScreenState();
}

class _SurahPlayerScreenState extends ConsumerState<SurahPlayerScreen> {
  late final AudioService _audio;
  late SurahModel _surah;
  final _scroll = ScrollController();
  final Map<int, GlobalKey> _ayahKeys = {};

  int? _playingAyah;
  int _wordIndex = -1;
  bool _loopAyah = false;

  /// Seçicide gösterilen grup: namaz duaları ya da sureler.
  late bool _duaGroup = _surah.isDua;
  bool _playing = false;
  int _runToken = 0;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _surah = CurriculumRepository.surah(
      widget.initialSurahId ?? CurriculumRepository.surahs.first.id,
    );
  }

  @override
  void dispose() {
    _runToken++;
    _audio.stopVoice();
    _scroll.dispose();
    super.dispose();
  }

  void _select(SurahModel s) {
    _stop();
    setState(() {
      _surah = s;
      _ayahKeys.clear();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _stop() {
    _runToken++;
    _audio.stopVoice();
    setState(() {
      _playing = false;
      _playingAyah = null;
      _wordIndex = -1;
    });
  }

  Future<void> _playFrom(int start) async {
    final token = ++_runToken;
    setState(() => _playing = true);
    var i = start;
    while (mounted && token == _runToken && i < _surah.ayahs.length) {
      final ayah = _surah.ayahs[i];
      setState(() {
        _playingAyah = i;
        _wordIndex = 0;
      });
      _ensureVisible(i);
      await _audio.playAyah(
        _surah,
        ayah,
        onWord: (w) {
          if (mounted && token == _runToken) setState(() => _wordIndex = w);
        },
      );
      if (!mounted || token != _runToken) return;
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted || token != _runToken) return;
      if (!_loopAyah) i++;
    }
    if (!mounted || token != _runToken) return;
    setState(() {
      _playing = false;
      _playingAyah = null;
      _wordIndex = -1;
    });
    // Sonuna kadar dinlenen sure yıldız kazandırır.
    final first = ref.read(progressProvider).starsFor(_surah.id) == 0;
    final result = ref.read(progressProvider.notifier).recordUnit(_surah.id, 3);
    if (first && mounted) {
      await showStarReward(
        context,
        stars: 3,
        title: '${_surah.title} tamamlandı!',
        subtitle: result.islandJustCompleted
            ? 'Bütün sure ve duaları dinledin. Sen bir Deniz Feneri yıldızısın!'
            : null,
      );
    }
  }

  void _ensureVisible(int i) {
    final ctx = _ayahKeys[i]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 400),
        alignment: 0.2,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(progressProvider);
    final showReading = p.showTransliteration;

    return AdventureScaffold(
      title: 'Deniz Feneri',
      background: OceanBackgroundStyle.night,
      bottom: _Controls(
        playing: _playing,
        loop: _loopAyah,
        showReading: showReading,
        onPlay: () => _playing ? _stop() : _playFrom(_playingAyah ?? 0),
        onPrev: () => _playFrom(
          ((_playingAyah ?? 0) - 1).clamp(0, _surah.ayahs.length - 1),
        ),
        onNext: () => _playFrom(
          ((_playingAyah ?? -1) + 1).clamp(0, _surah.ayahs.length - 1),
        ),
        onLoop: () => setState(() => _loopAyah = !_loopAyah),
        onReading: () => ref
            .read(progressProvider.notifier)
            .setShowTransliteration(!showReading),
      ),
      body: Column(
        children: [
          // Grup seçici: Namaz Duaları / Sureler
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Row(
              children: [
                for (final (dua, label, icon) in [
                  (true, 'Namaz Duaları', Icons.mosque_rounded),
                  (false, 'Sureler', Icons.menu_book_rounded),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _duaGroup = dua),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _duaGroup == dua
                                ? AppColors.goldLight
                                : const Color(0x33FFFFFF),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: _duaGroup == dua
                                  ? AppColors.woodLight
                                  : const Color(0x55FFFFFF),
                              width: 2,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                icon,
                                size: 20,
                                color: _duaGroup == dua
                                    ? AppColors.wood
                                    : Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                label,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  color: _duaGroup == dua
                                      ? AppColors.wood
                                      : Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Sure seçici
          SizedBox(
            height: 64,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final s in CurriculumRepository.surahs.where(
                  (s) => s.isDua == _duaGroup,
                ))
                  Padding(
                    padding: const EdgeInsets.only(right: 8, top: 6, bottom: 6),
                    child: ChoiceChip(
                      selected: s.id == _surah.id,
                      onSelected: (_) => _select(s),
                      avatar: p.starsFor(s.id) > 0
                          ? const Icon(
                              Icons.star_rounded,
                              color: AppColors.gold,
                            )
                          : null,
                      label: Text(
                        s.title,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      selectedColor: AppColors.goldLight,
                      backgroundColor: AppColors.sand,
                      side: const BorderSide(
                        color: AppColors.woodLight,
                        width: 2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [
                _Header(surah: _surah),
                const SizedBox(height: 12),
                for (var i = 0; i < _surah.ayahs.length; i++)
                  _AyahCard(
                    key: _ayahKeys.putIfAbsent(i, GlobalKey.new),
                    ayah: _surah.ayahs[i],
                    active: _playingAyah == i,
                    wordIndex: _playingAyah == i ? _wordIndex : -1,
                    showReading: showReading,
                    onTap: () => _playFrom(i),
                    onReadAloud: () {
                      _stop();
                      showReadAloud(
                        context,
                        surah: _surah,
                        ayah: _surah.ayahs[i],
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.surah});
  final SurahModel surah;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: AppColors.gold, width: 5),
        boxShadow: softShadow(const Color(0x66000000)),
      ),
      child: Column(
        children: [
          ArabicText(
            surah.arabicTitle,
            fontSize: 44,
            height: 1.9,
            color: AppColors.wood,
          ),
          Text(
            surah.title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Consumer(
                builder: (_, ref, _) => GuidePortrait(
                  guide: ref.watch(progressProvider.select((p) => p.guide)),
                  size: 56,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  surah.summary,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AyahCard extends StatelessWidget {
  const _AyahCard({
    super.key,
    required this.ayah,
    required this.active,
    required this.wordIndex,
    required this.showReading,
    required this.onTap,
    required this.onReadAloud,
  });

  final AyahModel ayah;
  final bool active;
  final int wordIndex;
  final bool showReading;
  final VoidCallback onTap;
  final VoidCallback onReadAloud;

  @override
  Widget build(BuildContext context) {
    final words = ayah.words;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFFFBEB) : Colors.white,
          borderRadius: AppRadii.cardRadius,
          border: Border.all(
            color: active ? AppColors.gold : AppColors.woodLight,
            width: active ? 5 : 3,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppColors.goldLight.withValues(alpha: 0.6),
                    blurRadius: 20,
                  ),
                ]
              : softShadow(const Color(0x33000000)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: active
                      ? AppColors.gold
                      : AppColors.woodLight,
                  child: Text(
                    '${ayah.number}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const Spacer(),
                // Sesli okuma kontrolü: çocuk okur, telefon dinler.
                Semantics(
                  button: true,
                  label: 'Ben okuyayım',
                  child: GestureDetector(
                    key: Key('read_aloud_${ayah.number}'),
                    onTap: onReadAloud,
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF34D399), Color(0xFF059669)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.mic_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Ben okuyayım',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Icon(
                  active ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
                  color: active ? AppColors.gold : AppColors.woodLight,
                ),
              ],
            ),
            // Karaoke: kelime kelime altın vurgu
            Directionality(
              textDirection: TextDirection.rtl,
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  for (var i = 0; i < words.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: i == wordIndex
                            ? AppColors.goldLight.withValues(alpha: 0.55)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ArabicText(
                        words[i],
                        fontSize: 34,
                        height: 2.1,
                        color: i == wordIndex
                            ? const Color(0xFFB45309)
                            : (active && i < wordIndex
                                  ? AppColors.oceanDeep
                                  : AppColors.ink),
                      ),
                    ),
                ],
              ),
            ),
            if (showReading) ...[
              const SizedBox(height: 4),
              Text(
                ayah.transliteration,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                  color: AppColors.oceanDeep,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              ayah.meaning,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF57534E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.playing,
    required this.loop,
    required this.showReading,
    required this.onPlay,
    required this.onPrev,
    required this.onNext,
    required this.onLoop,
    required this.onReading,
  });

  final bool playing;
  final bool loop;
  final bool showReading;
  final VoidCallback onPlay;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onLoop;
  final VoidCallback onReading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.woodLight,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: AppColors.wood, width: 4),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _Toggle(
            icon: Icons.translate_rounded,
            label: 'Okunuş',
            on: showReading,
            onTap: onReading,
          ),
          IconButton(
            onPressed: onPrev,
            icon: const Icon(
              Icons.skip_previous_rounded,
              color: AppColors.sand,
              size: 36,
            ),
            tooltip: 'Önceki ayet',
          ),
          GestureDetector(
            onTap: onPlay,
            child: CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.success,
              child: Icon(
                playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 44,
              ),
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(
              Icons.skip_next_rounded,
              color: AppColors.sand,
              size: 36,
            ),
            tooltip: 'Sonraki ayet',
          ),
          _Toggle(
            icon: Icons.repeat_one_rounded,
            label: 'Tekrar',
            on: loop,
            onTap: onLoop,
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.icon,
    required this.label,
    required this.on,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? AppColors.goldLight : Colors.transparent,
            border: Border.all(color: AppColors.sand, width: 2),
          ),
          child: Icon(
            icon,
            color: on ? AppColors.wood : AppColors.sand,
            size: 22,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.sand,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
