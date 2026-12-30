import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/voice_lines.dart';
import '../../models/island_model.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/confetti_overlay.dart';
import '../../shared/widgets/explorer_avatar.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../../shared/widgets/parental_gate.dart';
import '../../shared/widgets/wooden_button.dart';
import '../../shared/widgets/name_entry.dart';
import 'widgets/island_sheet.dart';
import 'widgets/island_tile.dart';
import 'widgets/ocean_life.dart';

/// Ana harita: alttan yukarı kıvrılan, ahşap köprülerle bağlı ada zinciri.
class IslandMapScreen extends ConsumerStatefulWidget {
  const IslandMapScreen({super.key});

  @override
  ConsumerState<IslandMapScreen> createState() => _IslandMapScreenState();
}

class _IslandMapScreenState extends ConsumerState<IslandMapScreen> {
  static const double _spacing = 235;
  static const double _bottomPad = 260;
  static const double _topPad = 150;
  static const double _tileSize = 190;

  final _scroll = ScrollController();
  VoiceLine _guide = VoiceLines.mapIntro;
  MascotMood _mood = MascotMood.idle;

  @override
  void initState() {
    super.initState();
    final p = ref.read(progressProvider);
    // Karşılama uygulama her açıldığında bir kez söylenir.
    final notifier = ref.read(progressProvider.notifier);
    if (!notifier.greeted && p.hasName) {
      notifier.greeted = true;
      _guide = _greeting(p);
      _mood = MascotMood.happy;
    } else if (!p.hasName) {
      _guide = VoiceLines.askName;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _scrollToCurrent();
      if (!ref.read(progressProvider).hasName && mounted) {
        await askChildName(context);
        if (!mounted) return;
        ref.read(progressProvider.notifier).greeted = true;
        setState(() {
          _guide = _greeting(ref.read(progressProvider));
          _mood = MascotMood.happy;
        });
      }
    });
  }

  VoiceLine _greeting(UserProgress p) => VoiceLines.greeting(
    p,
    previousVisit: ref.read(progressProvider.notifier).previousVisit,
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  int _currentIndex(UserProgress p) {
    for (final island in CurriculumRepository.islands) {
      if (!p.completedIslands.contains(island.id)) return island.index;
    }
    return CurriculumRepository.islands.length - 1;
  }

  void _scrollToCurrent() {
    if (!_scroll.hasClients) return;
    final p = ref.read(progressProvider);
    final i = _currentIndex(p);
    final viewport = _scroll.position.viewportDimension;
    final target = (_bottomPad + i * _spacing - viewport / 2).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
    );
  }

  /// Ada merkezinin yatay oranı (kıvrımlı yol).
  static double _xFactor(int i) => 0.5 + 0.24 * math.sin(i * 1.25 + 0.4);

  void _openIsland(IslandModel island, UserProgress p) {
    final audio = ref.read(audioServiceProvider);
    if (!IslandRules.isUnlocked(p, island)) {
      audio.playSfx(Sfx.wrong);
      setState(() {
        _guide = VoiceLines.mapLocked(island);
        _mood = MascotMood.oops;
      });
      return;
    }
    audio.playSfx(Sfx.whoosh);
    setState(() => _mood = MascotMood.happy);
    switch (island.section) {
      case IslandSection.letters ||
          IslandSection.harakat ||
          IslandSection.words:
        showIslandSheet(context, island);
      case IslandSection.surahs:
        context.push(AppRoutes.surahs);
      case IslandSection.funfair:
        context.push(AppRoutes.games(island.id));
    }
  }

  void _openComingSoon(ComingSoonIsland island) {
    ref.read(audioServiceProvider).playSfx(Sfx.tap);
    setState(() {
      _guide = VoiceLines.comingSoon;
      _mood = MascotMood.talking;
    });
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.sand,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: AppColors.gold, width: 5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🏝️', style: TextStyle(fontSize: 64)),
              const Text(
                'Gizemli Ada',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.wood,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '🚧 Çok yakında açılıyor! 🚧',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.oceanDeep,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Bu adada neler olacak? Çok yakında göreceksin!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 18),
              WoodenButton(
                label: 'Sabırsızlanıyorum!',
                icon: Icons.favorite_rounded,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openParent() async {
    if (await showParentalGate(context) && mounted) {
      context.push(AppRoutes.parent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(progressProvider);
    final islands = CurriculumRepository.islands;
    final soon = CurriculumRepository.comingSoon;
    final total = islands.length + soon.length;
    final current = _currentIndex(p);
    final height = _bottomPad + (total - 1) * _spacing + _topPad + _tileSize;

    return Scaffold(
      body: OceanBackground(
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final width = box.maxWidth;
                Offset center(int i) => Offset(
                  width * _xFactor(i),
                  height - _bottomPad - i * _spacing,
                );

                return SingleChildScrollView(
                  controller: _scroll,
                  reverse: true,
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: OceanLife(
                            islandCenters: [
                              for (var i = 0; i < total; i++) center(i),
                            ],
                          ),
                        ),
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: BridgesPainter(
                                centers: [
                                  for (var i = 0; i < total; i++) center(i),
                                ],
                                open: [
                                  for (final island in islands)
                                    p.unlockAll ||
                                        p.completedIslands.contains(island.id),
                                  // Yakında adalarına giden köprüler yapımda.
                                  for (var k = 0; k < soon.length; k++) false,
                                ],
                              ),
                            ),
                          ),
                        ),
                        for (final island in islands)
                          Positioned(
                            left: center(island.index).dx - _tileSize / 2,
                            top: center(island.index).dy - _tileSize / 2,
                            width: _tileSize,
                            height: _tileSize + 40,
                            // Her ada kendi katmanında: süsleri oynarken
                            // haritanın geri kalanı yeniden çizilmez.
                            child: RepaintBoundary(
                              child: IslandTile(
                                island: island,
                                unlocked: IslandRules.isUnlocked(p, island),
                                completed: p.completedIslands.contains(
                                  island.id,
                                ),
                                isCurrent: island.index == current,
                                stars: IslandRules.islandStars(p, island),
                                onTap: () => _openIsland(island, p),
                              ),
                            ),
                          ),
                        for (var k = 0; k < soon.length; k++)
                          Positioned(
                            left: center(islands.length + k).dx - _tileSize / 2,
                            top: center(islands.length + k).dy - _tileSize / 2,
                            width: _tileSize,
                            height: _tileSize + 40,
                            child: RepaintBoundary(
                              child: ComingSoonTile(
                                island: soon[k],
                                onTap: () => _openComingSoon(soon[k]),
                              ),
                            ),
                          ),
                        // Kaşif, şu anki adanın yanında bekler.
                        if (p.avatar != null)
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 600),
                            left:
                                center(current).dx +
                                (_xFactor(current) > 0.5
                                    ? -_tileSize / 2 - 22
                                    : _tileSize / 2 - 38),
                            top: center(current).dy - 70,
                            child: IgnorePointer(
                              child: ExplorerAvatarView(
                                avatar: p.avatar!,
                                size: 60,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            // Üst bar
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: _TopBar(progress: p, onParent: _openParent),
              ),
            ),
            // Bilge Baykuş
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: SafeArea(
                top: false,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: MascotGuide(
                    message: _guide.text,
                    audioKey: _guide.key,
                    fallbackAudioKey: _guide.fallbackKey,
                    mood: _mood,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.progress, required this.onParent});
  final UserProgress progress;
  final VoidCallback onParent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (progress.avatar != null)
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.woodLight, width: 4),
            ),
            child: ExplorerAvatarView(avatar: progress.avatar!, size: 50),
          ),
        const SizedBox(width: 8),
        if (progress.avatar != null)
          _Pill(
            child: Text(
              explorerTitle(progress),
              style: const TextStyle(
                color: AppColors.sand,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
          ),
        const Spacer(),
        _Pill(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const StarIcon(size: 24),
              const SizedBox(width: 6),
              Text(
                '${progress.totalStars}',
                key: const Key('total_stars'),
                style: const TextStyle(
                  color: AppColors.sand,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        RoundWoodIcon(
          icon: Icons.lock_rounded,
          semanticLabel: 'Ebeveyn alanı',
          onTap: onParent,
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.woodLight,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.wood, width: 3),
      boxShadow: const [BoxShadow(color: AppColors.wood, offset: Offset(0, 4))],
    ),
    child: child,
  );
}

/// Adalar arasındaki ahşap köprüler.
class BridgesPainter extends CustomPainter {
  BridgesPainter({required this.centers, required this.open});

  final List<Offset> centers;

  /// open[i]: i. adadan (i+1). adaya giden köprü açık mı?
  final List<bool> open;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < centers.length - 1; i++) {
      _bridge(canvas, centers[i], centers[i + 1], open[i]);
    }
  }

  void _bridge(Canvas canvas, Offset a, Offset b, bool isOpen) {
    final dir = b - a;
    final len = dir.distance;
    final unit = dir / len;
    final normal = Offset(-unit.dy, unit.dx);
    const halfWidth = 16.0;

    // Ada kenarlarından başlat.
    final start = a + unit * 62;
    final end = b - unit * 62;
    final span = (end - start).distance;

    if (!isOpen) {
      // Kurulmamış köprü: sisli, kesik çizgili iz.
      final dash = Paint()
        ..color = const Color(0x66FFFFFF)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      for (var d = 0.0; d < span; d += 22) {
        final p1 = start + unit * d;
        final p2 = start + unit * math.min(d + 10, span);
        canvas.drawLine(p1, p2, dash);
      }
      return;
    }

    // Halatlar
    final rope = Paint()
      ..color = const Color(0xFF78350F)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    // Tahtalar
    final plank = Paint()..color = AppColors.woodLight;
    final plankEdge = Paint()
      ..color = AppColors.wood
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var d = 0.0; d < span; d += 16) {
      final c = start + unit * (d + 6);
      final path = Path()
        ..moveTo(
          (c + normal * halfWidth - unit * 5).dx,
          (c + normal * halfWidth - unit * 5).dy,
        )
        ..lineTo(
          (c + normal * halfWidth + unit * 5).dx,
          (c + normal * halfWidth + unit * 5).dy,
        )
        ..lineTo(
          (c - normal * halfWidth + unit * 5).dx,
          (c - normal * halfWidth + unit * 5).dy,
        )
        ..lineTo(
          (c - normal * halfWidth - unit * 5).dx,
          (c - normal * halfWidth - unit * 5).dy,
        )
        ..close();
      canvas.drawPath(
        path.shift(const Offset(0, 4)),
        Paint()..color = const Color(0x33000000),
      );
      canvas.drawPath(path, plank);
      canvas.drawPath(path, plankEdge);
    }
    canvas.drawLine(start + normal * halfWidth, end + normal * halfWidth, rope);
    canvas.drawLine(start - normal * halfWidth, end - normal * halfWidth, rope);
  }

  @override
  bool shouldRepaint(BridgesPainter old) =>
      old.centers != centers || old.open.toString() != open.toString();
}
