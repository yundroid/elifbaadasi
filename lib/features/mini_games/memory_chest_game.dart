import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'mini_games_hub_screen.dart';

class MemoryCard {
  MemoryCard({required this.letter, required this.showName});
  final LetterModel letter;

  /// Usta modda çiftin bir kartı harfin adını gösterir (ب ↔ "Be").
  final bool showName;
  bool faceUp = false;
  bool matched = false;
}

/// Saf deste oluşturucu (test edilebilir): her harften iki kart.
List<MemoryCard> buildMemoryDeck(
  List<LetterModel> pool, {
  required int cardCount,
  required bool nameCards,
  required math.Random random,
}) {
  final letters = List.of(pool)..shuffle(random);
  final chosen = letters.take(cardCount ~/ 2);
  final deck = <MemoryCard>[
    for (final l in chosen) ...[
      MemoryCard(letter: l, showName: false),
      MemoryCard(letter: l, showName: nameCards),
    ],
  ];
  return deck..shuffle(random);
}

/// Hazine Sandığı Hafıza Kartları.
class MemoryChestGame extends ConsumerStatefulWidget {
  const MemoryChestGame({super.key, required this.islandId});
  final String islandId;

  @override
  ConsumerState<MemoryChestGame> createState() => _MemoryChestGameState();
}

class _MemoryChestGameState extends ConsumerState<MemoryChestGame> {
  late final AudioService _audio;
  late final AgeMode _mode;
  late final List<MemoryCard> _cards;
  final List<MemoryCard> _open = [];
  int _mistakes = 0;
  bool _locked = false;
  MascotMood _mood = MascotMood.idle;

  int get _pairs => _cards.length ~/ 2;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _mode = ref.read(progressProvider).ageMode;
    _cards = buildMemoryDeck(
      CurriculumRepository.lettersOf(
        CurriculumRepository.island(widget.islandId),
      ),
      cardCount: _mode.memoryCardCount,
      nameCards: _mode == AgeMode.big,
      random: math.Random(),
    );
  }

  @override
  void dispose() {
    _audio.stopVoice();
    super.dispose();
  }

  Future<void> _flip(MemoryCard card) async {
    if (_locked || card.faceUp || card.matched) return;
    _audio.playSfx(Sfx.flip);
    _audio.playLetter(card.letter);
    setState(() {
      card.faceUp = true;
      _open.add(card);
    });
    if (_open.length < 2) return;

    _locked = true;
    final a = _open[0];
    final b = _open[1];
    final notifier = ref.read(progressProvider.notifier);
    if (a.letter.id == b.letter.id) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      _audio.playSfx(Sfx.correct);
      notifier.recordAnswer(correct: true);
      setState(() {
        a.matched = b.matched = true;
        _mood = MascotMood.happy;
      });
    } else {
      notifier.recordAnswer(correct: false, unitId: a.letter.id);
      await Future<void>.delayed(const Duration(milliseconds: 1000));
      _audio.playSfx(Sfx.wrong);
      setState(() {
        a.faceUp = b.faceUp = false;
        _mistakes++;
        _mood = MascotMood.oops;
      });
    }
    _open.clear();
    _locked = false;

    if (_cards.every((c) => c.matched) && mounted) {
      final stars = _mistakes <= _pairs ~/ 2
          ? 3
          : _mistakes <= _pairs + 1
          ? 2
          : 1;
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      await finishMiniGame(
        context,
        ref,
        islandId: widget.islandId,
        gameId: CurriculumRepository.gameMemory,
        stars: stars,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final columns = _cards.length == 6 ? 3 : 4;
    final matched = _cards.where((c) => c.matched).length ~/ 2;
    return AdventureScaffold(
      title: 'Hazine Sandığı',
      trailing: Text(
        '💎 $matched / $_pairs',
        style: const TextStyle(
          color: AppColors.sand,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
      bottom: Align(
        alignment: Alignment.centerLeft,
        child: MascotGuide(
          message: _mode == AgeMode.big
              ? 'Harfi ve adını eşleştir! Kartlar açılınca sesini dinle.'
              : 'Kartları çevir, aynı harfleri bul!',
          audioKey: 'memory_intro_${_mode.name}',
          mood: _mood,
          size: 80,
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.8,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final c in _cards)
                  _FlipCard(card: c, onTap: () => _flip(c)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FlipCard extends StatelessWidget {
  const _FlipCard({required this.card, required this.onTap});
  final MemoryCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final up = card.faceUp || card.matched;
    return Semantics(
      button: true,
      label: up ? card.letter.name : 'Kapalı kart',
      child: GestureDetector(
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: up ? 1 : 0),
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeInOut,
          builder: (_, t, _) {
            final showFront = t >= 0.5;
            final angle = t * math.pi;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(angle),
              child: showFront
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(math.pi),
                      child: _Front(card: card),
                    )
                  : const _Back(),
            );
          },
        ),
      ),
    );
  }
}

class _Back extends StatelessWidget {
  const _Back();

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.woodLight, AppColors.wood],
      ),
      borderRadius: AppRadii.cardRadius,
      border: Border.all(color: AppColors.goldLight, width: 4),
      boxShadow: softShadow(const Color(0x55000000)),
    ),
    child: const Center(child: Text('🧰', style: TextStyle(fontSize: 44))),
  );
}

class _Front extends StatelessWidget {
  const _Front({required this.card});
  final MemoryCard card;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 300),
    decoration: BoxDecoration(
      color: card.matched ? const Color(0xFFD1FAE5) : AppColors.sand,
      borderRadius: AppRadii.cardRadius,
      border: Border.all(
        color: card.matched ? AppColors.success : AppColors.gold,
        width: 4,
      ),
      boxShadow: softShadow(const Color(0x55000000)),
    ),
    child: Center(
      child: card.showName
          ? Text(
              card.letter.name,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: AppColors.oceanDeep,
              ),
            )
          : ArabicText(card.letter.arabic, fontSize: 52, height: 1.5),
    ),
  );
}
