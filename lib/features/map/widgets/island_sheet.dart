import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/curriculum_data.dart';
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
    final gamesDone = CurriculumRepository.miniGames
        .where((g) => p.gameStarsFor(island.id, g) > 0)
        .length;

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
              '${island.emoji} ${island.title}',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: AppColors.wood,
              ),
            ),
            const SizedBox(height: 14),
            // Arapça sırası: sağdan sola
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
                  ? 'Ada Sonu Oyunları ($gamesDone/3)'
                  : 'Önce 5 harfi öğren',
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
