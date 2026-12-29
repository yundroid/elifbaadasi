import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/game_pools.dart';
import '../../models/island_model.dart';
import '../../data/voice_lines.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/confetti_overlay.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../../shared/widgets/star_reward_dialog.dart';
import '../../shared/widgets/name_entry.dart';
import '../../shared/widgets/wooden_button.dart';
import '../../data/game_levels.dart';

/// Mini oyun sonucunu kaydeder, kutlar ve merkeze döner (tek oturumluk
/// Eğlence Adası oyunları için).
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

/// Bir seviyeyi bitirir: kaydeder, yıldızları gösterir ve "Sonraki Seviye"
/// ile bir sonrakine geçer.
Future<void> finishGameLevel(
  BuildContext context,
  WidgetRef ref, {
  required String islandId,
  required String gameId,
  required int level,
  required int stars,
}) async {
  final result = ref
      .read(progressProvider.notifier)
      .recordLevel(islandId, gameId, level, stars);
  final last = level >= levelCountFor(islandId);
  final next = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0xAA0E7490),
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (context, _, _) => _LevelDoneDialog(
      level: level,
      stars: stars,
      bridgeUnlocked: result.islandJustCompleted,
      last: last,
    ),
    transitionBuilder: (_, a, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
      child: child,
    ),
  );
  if (!context.mounted) return;
  if (next == true && !last) {
    context.pushReplacement(AppRoutes.game(islandId, gameId, level: level + 1));
  } else {
    context.pop();
  }
}

class _LevelDoneDialog extends StatelessWidget {
  const _LevelDoneDialog({
    required this.level,
    required this.stars,
    required this.bridgeUnlocked,
    required this.last,
  });

  final int level;
  final int stars;
  final bool bridgeUnlocked;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final boss = level % 10 == 0;
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.sand,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.gold, width: 6),
            boxShadow: softShadow(const Color(0x66000000)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(boss ? '👑' : '🎉', style: const TextStyle(fontSize: 56)),
              Text(
                last
                    ? 'Bütün seviyeler bitti!'
                    : boss
                    ? 'Büyük seviye $level tamam!'
                    : 'Seviye $level tamam!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppColors.wood,
                ),
              ),
              const SizedBox(height: 4),
              const PersonalPraise(),
              const SizedBox(height: 8),
              StarRow(stars: stars, size: 44),
              if (bridgeUnlocked) ...[
                const SizedBox(height: 8),
                const Text(
                  '🌉 Bir sonraki adaya giden köprü açıldı!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.success,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (!last)
                WoodenButton(
                  label: 'Sonraki Seviye',
                  icon: Icons.play_arrow_rounded,
                  color: AppColors.success,
                  darkColor: const Color(0xFF15803D),
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              const SizedBox(height: 10),
              WoodenButton(
                label: 'Seviyeler',
                icon: Icons.grid_view_rounded,
                fontSize: 18,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Oyun kartı bilgisi (başka ekranlar da kullanır).
GameInfo gameInfo(String id) => _gameInfo[id]!;

class GameInfo {
  const GameInfo(this.id, this.title, this.emoji, this.description);
  final String id;
  final String title;
  final String emoji;
  final String description;
}

const _gameInfo = {
  GamePools.balloons: GameInfo(
    GamePools.balloons,
    'Ses Balonları',
    '🎈',
    'Duyduğun sesin balonunu patlat!',
  ),
  GamePools.dots: GameInfo(
    GamePools.dots,
    'İkiz Harfler ve Nokta Avı',
    '🔍',
    'Harfin noktalarını doğru yere koy!',
  ),
  GamePools.memory: GameInfo(
    GamePools.memory,
    'Hazine Sandığı',
    '🧰',
    'Kartları çevir, eşleri bul!',
  ),
  GamePools.marks: GameInfo(
    GamePools.marks,
    'Hareke Ustası',
    '🖌️',
    'Doğru işareti harfin üstüne sürükle!',
  ),
  GamePools.missing: GameInfo(
    GamePools.missing,
    'Eksik Parça',
    '🧩',
    'Kelimenin kayıp parçasını bul!',
  ),
  GamePools.mole: GameInfo(
    GamePools.mole,
    'Köstebek Avı',
    '🔨',
    'Deliklerden çıkan harflerden doğrusuna çabuk vur!',
  ),
  GamePools.wheel: GameInfo(
    GamePools.wheel,
    'Şans Çarkı',
    '🎡',
    'Çarkı çevir, gelen görevi yap, puanları topla!',
  ),
  GamePools.race: GameInfo(
    GamePools.race,
    'Harf Rallisi',
    '🏎️',
    'Arabanı sür, duyduğun harfe ulaş!',
  ),
  GamePools.match: GameInfo(
    GamePools.match,
    'Şeker Bahçesi',
    '🍭',
    'Aynı şekerden üçünü yan yana getir, patlat!',
  ),
  GamePools.fish: GameInfo(
    GamePools.fish,
    'Balık Avı',
    '🐟',
    'Duyduğun sesi taşıyan balığı yakala!',
  ),
  GamePools.quiz: GameInfo(
    GamePools.quiz,
    'Büyük Yarışma',
    '🏆',
    'Harfler, harekeler, şedde, cezm, kelimeler: hepsi bir arada!',
  ),
};

/// Ada sonu: köprüyü açmak için sırayla oynanan mini oyunlar.
class MiniGamesHubScreen extends ConsumerWidget {
  const MiniGamesHubScreen({super.key, required this.islandId});
  final String islandId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final island = CurriculumRepository.island(islandId);
    final completed = p.completedIslands.contains(islandId);
    final games = GamePools.gamesFor(island).map((g) => _gameInfo[g]!).toList();
    final funfair = island.section == IslandSection.funfair;
    final guide = completed
        ? VoiceLines.gamesDone
        : funfair
        ? VoiceLines.funfairIntro
        : VoiceLines.gamesIntro;

    return AdventureScaffold(
      title: funfair ? island.title : '${island.title} · Oyunlar',
      bottom: Align(
        alignment: Alignment.centerLeft,
        child: MascotGuide(message: guide.text, audioKey: guide.key),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (var i = 0; i < games.length; i++)
            Builder(
              builder: (context) {
                final g = games[i];
                final stars = p.gameStarsFor(islandId, g.id);
                final unlocked = IslandRules.isGameUnlocked(p, island, i);
                final leveled = GamePools.leveled(g.id);
                final reached = p.levelReached(islandId, g.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _GameCard(
                    info: g,
                    stars: stars,
                    unlocked: unlocked,
                    levelText: leveled
                        ? 'Seviye $reached / ${levelCountFor(islandId)}'
                        : null,
                    onTap: () => context.push(
                      !leveled
                          ? AppRoutes.game(islandId, g.id)
                          : funfair
                          // Eğlence Adası'nda seviye seçmeden kaldığın yerden.
                          ? AppRoutes.game(
                              islandId,
                              g.id,
                              level: math.min(
                                reached + 1,
                                levelCountFor(islandId),
                              ),
                            )
                          : AppRoutes.levels(islandId, g.id),
                    ),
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
    this.levelText,
  });

  final GameInfo info;
  final int stars;
  final bool unlocked;
  final String? levelText;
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
                      Row(
                        children: [
                          StarRow(stars: stars, size: 22),
                          if (levelText != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              '🏁 $levelText',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: AppColors.oceanDeep,
                              ),
                            ),
                          ],
                        ],
                      ),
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
