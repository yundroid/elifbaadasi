import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/curriculum_data.dart';
import '../../../data/game_pools.dart';
import '../../../data/rhymes_data.dart';
import '../../../models/island_model.dart';
import '../../../shared/widgets/arabic_text.dart';
import '../../../shared/widgets/confetti_overlay.dart';
import '../../../shared/widgets/wooden_button.dart';

/// Harf adasının içi: 5 harf taşı + ada sonu mini oyunlar.
Future<void> showIslandSheet(BuildContext context, IslandModel island) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => IslandSheet(island: island),
  );
}

class IslandSheet extends ConsumerWidget {
  const IslandSheet({super.key, required this.island});
  final IslandModel island;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final letters = CurriculumRepository.lettersOf(island);
    final gamesOpen = IslandRules.lettersDone(p, island);
    final games = GamePools.gamesFor(island);
    final gamesDone = games
        .where((g) => p.gameStarsFor(island.id, g) > 0)
        .length;
    final required = IslandRules.requiredGames(island);
    final isLetters = island.section == IslandSection.letters;
    final lessonDone = island.unitIds.every((u) => p.starsFor(u) > 0);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(color: AppColors.woodLight, width: 6),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.woodLight,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              island.title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: AppColors.wood,
              ),
            ),
            const SizedBox(height: 14),
            if (!isLetters) ...[
              // Hareke ve kelime adaları: tek ders + oyunlar.
              Directionality(
                textDirection: TextDirection.rtl,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  children: [
                    for (final b in GamePools.badges(island))
                      ArabicText(b, fontSize: 44, height: 1.8),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              WoodenButton.green(
                label: island.section == IslandSection.words
                    ? 'Kelime Yapbozu'
                    : 'Derse Başla',
                icon: lessonDone
                    ? Icons.replay_rounded
                    : Icons.play_arrow_rounded,
                expand: true,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push(
                    island.section == IslandSection.words
                        ? AppRoutes.words
                        : AppRoutes.harakat(island.id),
                  );
                },
              ),
            ],
            // Arapça sırası: sağdan sola
            if (isLetters)
              Directionality(
                textDirection: TextDirection.rtl,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < letters.length; i++)
                      _LetterStone(
                        arabic: letters[i].arabic,
                        name: letters[i].name,
                        stars: p.starsFor(letters[i].id),
                        unlocked: IslandRules.isUnitUnlocked(p, island, i),
                        onTap: () {
                          final router = GoRouter.of(context);
                          Navigator.of(context).pop();
                          router.push(AppRoutes.lesson(letters[i].id));
                        },
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            WoodenButton(
              label: gamesOpen
                  ? (gamesDone >= required
                        ? 'Ada Oyunları ✓ ($gamesDone/${games.length})'
                        : 'Ada Oyunları ($gamesDone/$required)')
                  : isLetters
                  ? 'Önce 5 harfi öğren'
                  : 'Önce dersi bitir',
              icon: gamesOpen
                  ? Icons.videogame_asset_rounded
                  : Icons.lock_rounded,
              expand: true,
              onPressed: gamesOpen
                  ? () {
                      final router = GoRouter.of(context);
                      Navigator.of(context).pop();
                      router.push(AppRoutes.games(island.id));
                    }
                  : null,
            ),
            if (RhymesData.forIsland(island.id) case final rhyme?) ...[
              const SizedBox(height: 12),
              WoodenButton(
                label: 'Tekerleme: ${rhyme.title}',
                icon: Icons.music_note_rounded,
                color: const Color(0xFFA855F7),
                darkColor: const Color(0xFF7E22CE),
                expand: true,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push(AppRoutes.rhyme(rhyme.id));
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LetterStone extends StatelessWidget {
  const _LetterStone({
    required this.arabic,
    required this.name,
    required this.stars,
    required this.unlocked,
    required this.onTap,
  });

  final String arabic;
  final String name;
  final int stars;
  final bool unlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$name harfi${unlocked ? '' : ', kilitli'}',
      child: GestureDetector(
        onTap: unlocked ? onTap : null,
        child: Opacity(
          opacity: unlocked ? 1 : 0.45,
          child: Container(
            width: 96,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: stars > 0
                    ? const [Color(0xFFD1FAE5), Color(0xFF6EE7B7)]
                    : const [Colors.white, Color(0xFFE2E8F0)],
              ),
              borderRadius: AppRadii.cardRadius,
              border: Border.all(
                color: stars > 0 ? AppColors.success : AppColors.woodLight,
                width: 3,
              ),
              boxShadow: softShadow(const Color(0x44000000)),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 70,
                  child: unlocked
                      ? ArabicText(arabic, fontSize: 44, height: 1.6)
                      : const Icon(
                          Icons.lock_rounded,
                          size: 36,
                          color: Color(0xFF64748B),
                        ),
                ),
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                StarRow(stars: stars, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
