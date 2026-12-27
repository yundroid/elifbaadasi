import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/voice_lines.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/confetti_overlay.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../../shared/widgets/star_reward_dialog.dart';

/// Mini oyun sonucunu kaydeder, kutlar ve merkeze döner.
Future<void> finishMiniGame(
  BuildContext context,
  WidgetRef ref, {
  required String islandId,
  required String gameId,
  required int stars,
}) async {
  final result = ref
      .read(progressProvider.notifier)
      .recordGame(islandId, gameId, stars);
  await showStarReward(
    context,
    stars: stars,
    title: 'Oyun bitti, süpersin!',
    bridgeUnlocked: result.islandJustCompleted,
    subtitle: result.islandJustCompleted
        ? 'Bir sonraki adaya giden köprü artık açık!'
        : null,
  );
  if (context.mounted) context.pop();
}

class _GameInfo {
  const _GameInfo(this.id, this.title, this.emoji, this.description);
  final String id;
  final String title;
  final String emoji;
  final String description;
}

const _games = [
  _GameInfo(
    CurriculumRepository.gameBalloons,
    'Ses Balonları',
    '🎈',
    'Duyduğun harfin balonunu patlat!',
  ),
  _GameInfo(
    CurriculumRepository.gameDots,
    'İkiz Harfler ve Nokta Avı',
    '🔍',
    'Harfin noktalarını doğru yere koy!',
  ),
  _GameInfo(
    CurriculumRepository.gameMemory,
    'Hazine Sandığı',
    '🧰',
    'Kartları çevir, eşleri bul!',
  ),
];

/// Ada sonu: köprüyü açmak için sırayla oynanan 3 mini oyun.
class MiniGamesHubScreen extends ConsumerWidget {
  const MiniGamesHubScreen({super.key, required this.islandId});
  final String islandId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final island = CurriculumRepository.island(islandId);
    final completed = p.completedIslands.contains(islandId);

    return AdventureScaffold(
      title: '${island.title} · Oyunlar',
      bottom: Align(
        alignment: Alignment.centerLeft,
        child: MascotGuide(
          message:
              (completed ? VoiceLines.gamesDone : VoiceLines.gamesIntro).text,
          audioKey:
              (completed ? VoiceLines.gamesDone : VoiceLines.gamesIntro).key,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (var i = 0; i < _games.length; i++)
            Builder(
              builder: (context) {
                final g = _games[i];
                final stars = p.gameStarsFor(islandId, g.id);
                final unlocked =
                    p.unlockAll ||
                    i == 0 ||
                    p.gameStarsFor(islandId, _games[i - 1].id) > 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _GameCard(
                    info: g,
                    stars: stars,
                    unlocked: unlocked,
                    onTap: () => context.push(AppRoutes.game(islandId, g.id)),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.info,
    required this.stars,
    required this.unlocked,
    required this.onTap,
  });

  final _GameInfo info;
  final int stars;
  final bool unlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${info.title}${unlocked ? '' : ', kilitli'}',
      child: GestureDetector(
        onTap: unlocked ? onTap : null,
        child: Opacity(
          opacity: unlocked ? 1 : 0.55,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.sand,
              borderRadius: AppRadii.cardRadius,
              border: Border.all(
                color: stars > 0 ? AppColors.success : AppColors.woodLight,
                width: 5,
              ),
              boxShadow: softShadow(AppColors.wood.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Text(info.emoji, style: const TextStyle(fontSize: 52)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        info.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        info.description,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      StarRow(stars: stars, size: 22),
                    ],
                  ),
                ),
                Icon(
                  unlocked
                      ? Icons.play_circle_fill_rounded
                      : Icons.lock_rounded,
                  size: 44,
                  color: unlocked ? AppColors.success : const Color(0xFF64748B),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
