import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/game_levels.dart';
import '../../shared/ambient_clock.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/confetti_overlay.dart';
import 'mini_games_hub_screen.dart';

/// Bir oyunun 100 seviyesi: kıvrılan bir yol üstünde yuvarlak taşlar.
/// Geçilenler yıldızlı, sıradaki zıplar, sonrakiler kilitli. Her 10. seviye
/// taçlı "büyük seviye"dir.
class LevelSelectScreen extends ConsumerWidget {
  const LevelSelectScreen({
    super.key,
    required this.islandId,
    required this.gameId,
  });

  final String islandId;
  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final reached = p.levelReached(islandId, gameId);
    final next = math.min(reached + 1, kGameLevelCount);
    final info = gameInfo(gameId);
    final island = CurriculumRepository.island(islandId);
    return AdventureScaffold(
      title: '${info.emoji} ${info.title}',
      trailing: _Pill(text: '$reached / $kGameLevelCount'),
      body: LayoutBuilder(
        builder: (context, box) {
          const perRow = 5;
          const rowH = 92.0;
          final rows = (kGameLevelCount / perRow).ceil();
          final cellW = box.maxWidth / perRow;
          // Açılışta sıradaki seviyeye kaydır.
          final controller = ScrollController(
            initialScrollOffset: math.max(
              0,
              ((next - 1) ~/ perRow) * rowH - box.maxHeight / 2 + rowH,
            ),
          );
          return SingleChildScrollView(
            controller: controller,
            padding: const EdgeInsets.only(bottom: 24, top: 8),
            child: SizedBox(
              height: rows * rowH,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _PathPainter(rows, perRow, cellW, rowH),
                    ),
                  ),
                  for (var i = 0; i < kGameLevelCount; i++)
                    _positioned(
                      i,
                      perRow,
                      cellW,
                      rowH,
                      _LevelStone(
                        level: i + 1,
                        stars: p.levelStarsFor(islandId, gameId, i + 1),
                        unlocked: p.unlockAll || i + 1 <= next,
                        current: i + 1 == next,
                        color: island.color,
                        onTap: () => context.push(
                          AppRoutes.game(islandId, gameId, level: i + 1),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Satırlar yılan gibi kıvrılır: tek satırlar sağdan sola.
  static Offset centerOf(int i, int perRow, double cellW, double rowH) {
    final row = i ~/ perRow;
    var col = i % perRow;
    if (row.isOdd) col = perRow - 1 - col;
    return Offset((col + 0.5) * cellW, (row + 0.5) * rowH);
  }

  Widget _positioned(
    int i,
    int perRow,
    double cellW,
    double rowH,
    Widget child,
  ) {
    final c = centerOf(i, perRow, cellW, rowH);
    return Positioned(
      left: c.dx - 36,
      top: c.dy - 40,
      width: 72,
      height: 84,
      child: child,
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.rows, this.perRow, this.cellW, this.rowH);
  final int rows;
  final int perRow;
  final double cellW;
  final double rowH;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (var i = 0; i < kGameLevelCount; i++) {
      final c = LevelSelectScreen.centerOf(i, perRow, cellW, rowH);
      i == 0 ? path.moveTo(c.dx, c.dy) : path.lineTo(c.dx, c.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x66FDE68A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xAAFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_PathPainter old) => old.cellW != cellW;
}

class _LevelStone extends StatelessWidget {
  const _LevelStone({
    required this.level,
    required this.stars,
    required this.unlocked,
    required this.current,
    required this.color,
    required this.onTap,
  });

  final int level;
  final int stars;
  final bool unlocked;
  final bool current;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final boss = level % 10 == 0;
    final fill = !unlocked
        ? const Color(0xFF94A3B8)
        : stars > 0
        ? color
        : AppColors.gold;
    Widget stone = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: boss ? 62 : 54,
          height: boss ? 62 : 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.4),
              colors: [Color.lerp(fill, Colors.white, 0.45)!, fill],
            ),
            border: Border.all(
              color: current ? Colors.white : AppColors.wood,
              width: current ? 4 : 3,
            ),
            boxShadow: softShadow(const Color(0x55000000)),
          ),
          alignment: Alignment.center,
          child: unlocked
              ? Text(
                  boss ? '👑' : '$level',
                  style: TextStyle(
                    fontSize: boss ? 26 : 22,
                    fontWeight: FontWeight.w900,
                    color: AppColors.wood,
                  ),
                )
              : const Icon(Icons.lock_rounded, color: Colors.white, size: 24),
        ),
        const SizedBox(height: 2),
        if (unlocked && stars > 0)
          StarRow(stars: stars, size: 14)
        else if (boss)
          Text(
            '$level',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
      ],
    );
    if (current) {
      final still = stone;
      stone = AmbientBuilder(
        builder: (_, t) => Transform.translate(
          offset: Offset(0, -6 * math.sin(t * 4).abs()),
          child: still,
        ),
      );
    }
    return Semantics(
      button: unlocked,
      label: 'Seviye $level${unlocked ? '' : ', kilitli'}',
      child: GestureDetector(onTap: unlocked ? onTap : null, child: stone),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.wood,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      '🏁 $text',
      style: const TextStyle(
        color: AppColors.sand,
        fontWeight: FontWeight.w900,
        fontSize: 16,
      ),
    ),
  );
}
