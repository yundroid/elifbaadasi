import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/game_pools.dart';
import '../../data/voice_lines.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/explorer_avatar.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import 'mini_games_hub_screen.dart';
import '../../shared/widgets/game_fx.dart';
import 'widgets/game_widgets.dart';

class _RoadItem {
  _RoadItem({required this.id, required this.item, required this.lane});
  final int id;
  final GameItem item;
  final int lane;

  /// 0 = yolun tepesi, 1 = altı.
  double y = -0.12;
  bool hit = false;
  double hitT = 0;

  late final Widget view = RepaintBoundary(child: _Token(item: item));
}

/// Harf Rallisi: kaşif arabasıyla yolda ilerler; şerit değiştirip okunan
/// sesi taşıyan levhaya ulaşır, yanlışlara çarpmamaya çalışır. 3 seviye:
/// her seviyede yol hızlanır.
class LetterRaceGame extends ConsumerStatefulWidget {
  const LetterRaceGame({super.key, required this.islandId});
  final String islandId;

  @override
  ConsumerState<LetterRaceGame> createState() => _LetterRaceGameState();
}

class _LetterRaceGameState extends ConsumerState<LetterRaceGame>
    with SingleTickerProviderStateMixin {
  static const _lanes = 3;
  static const _carY = 0.8;

  final _rnd = math.Random();
  final _fx = GameFx();
  final _frame = ValueNotifier<int>(0);
  late final Ticker _ticker;
  late final AudioService _audio;
  late final AgeMode _mode;
  late final List<GameItem> _pool;
  ExplorerAvatar? _avatar;

  final List<_RoadItem> _items = [];
  Duration _last = Duration.zero;
  double _distance = 0;
  double _spawnTimer = 0;
  int _nextId = 0;
  int _sinceTarget = 0;

  int _lane = 1;
  double _carX = 1; // yumuşak şerit geçişi için kesirli şerit
  double _bump = 0; // çarpma sarsıntısı (saniye)

  late GameItem _target;
  int _level = 0;
  int _score = 0;
  int _mistakes = 0;
  int _streak = 0;
  bool _paused = true;
  bool _finished = false;
  MascotMood _mood = MascotMood.idle;

  bool get _big => _mode == AgeMode.big;
  List<int> get _goals => _big ? const [6, 8, 10] : const [4, 5, 6];
  int get _goal => _goals[_level];

  /// ekran yüksekliği / saniye
  double get _speed {
    final base = (_big ? 0.32 : 0.22) * (1 + _level * 0.22);
    return _bump > 0 ? base * 0.4 : base;
  }

  double get _spawnEvery => (_big ? 0.95 : 1.35) - _level * 0.1;

  /// Usta modun 2. seviyesinden sonra hedef yalnızca sesle verilir.
  bool get _showTarget => !_big || _level == 0;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    final p = ref.read(progressProvider);
    _mode = p.ageMode;
    _avatar = p.avatar;
    _pool = GamePools.items(CurriculumRepository.island(widget.islandId));
    _audio.prefetch(_pool.map((i) => i.assetPath));
    _target = _pool[_rnd.nextInt(_pool.length)];
    _ticker = createTicker(_tick)..start();
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      _paused = false;
      _spawnTimer = _spawnEvery;
      _announce();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    _fx.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  void _announce() {
    if (!mounted || _finished) return;
    _target.play(_audio);
  }

  void _steer(int dir) {
    final next = (_lane + dir).clamp(0, _lanes - 1);
    if (next == _lane) return;
    _lane = next;
    _audio.playSfx(Sfx.whoosh);
  }

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    if (_finished) return;
    // Araba şeride yumuşakça kayar.
    _carX += (_lane - _carX) * math.min(1, dt * 12);
    if (_bump > 0) _bump = math.max(0, _bump - dt);

    if (!_paused) {
      _distance += _speed * dt;
      _spawnTimer += dt;
      if (_spawnTimer >= _spawnEvery) {
        _spawnTimer = 0;
        _spawn();
      }
      for (final it in _items) {
        if (it.hit) {
          it.hitT += dt * 3;
          continue;
        }
        it.y += _speed * dt;
        // Arabaya değdi mi?
        if ((it.y - _carY).abs() < 0.05 && (it.lane - _carX).abs() < 0.5) {
          _collide(it);
        }
      }
      _items.removeWhere((it) => it.y > 1.15 || it.hitT > 1);
    }
    _frame.value++;
  }

  void _spawn() {
    final busy = {
      for (final it in _items)
        if (it.y < 0.18) it.lane,
    };
    final free = [
      for (var l = 0; l < _lanes; l++)
        if (!busy.contains(l)) l,
    ];
    if (free.isEmpty) return;
    final isTarget = _sinceTarget >= 2 || _rnd.nextDouble() < 0.4;
    GameItem item;
    if (isTarget) {
      item = _target;
      _sinceTarget = 0;
    } else {
      final similar = GamePools.similar(_target, _pool);
      final others = _pool
          .where((i) => i != _target && i.kind == _target.kind)
          .toList();
      final fallback = others.isNotEmpty
          ? others
          : _pool.where((i) => i != _target).toList();
      item =
          similar.isNotEmpty &&
              _rnd.nextDouble() < (_big ? 0.4 : 0.15) + _level * 0.15
          ? similar[_rnd.nextInt(similar.length)]
          : fallback[_rnd.nextInt(fallback.length)];
      _sinceTarget++;
    }
    _items.add(
      _RoadItem(
        id: _nextId++,
        item: item,
        lane: free[_rnd.nextInt(free.length)],
      ),
    );
  }

  void _collide(_RoadItem it) {
    it.hit = true;
    final notifier = ref.read(progressProvider.notifier);
    final carGlobal = _carGlobal();
    if (it.item == _target) {
      _audio.playSfx(Sfx.star);
      _target.play(_audio);
      notifier.recordAnswer(correct: true);
      _streak++;
      _fx.celebrate(global: carGlobal, streak: _streak);
      setState(() {
        _score++;
        _mood = MascotMood.happy;
      });
      if (_score >= _goal) {
        _levelDone();
      } else {
        _nextTarget();
      }
    } else {
      _audio.playSfx(Sfx.wrong);
      notifier.recordAnswer(correct: false, unitId: _target.id);
      _bump = 0.6;
      _streak = 0;
      setState(() {
        _mistakes++;
        _mood = MascotMood.oops;
      });
    }
  }

  final _roadKey = GlobalKey();

  Offset? _carGlobal() {
    final box = _roadKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final (left, laneW) = _roadGeometry(box.size.width);
    return box.localToGlobal(
      Offset(left + laneW * (_carX + 0.5), box.size.height * _carY - 40),
    );
  }

  /// Yolun sol kenarı ve şerit genişliği.
  (double, double) _roadGeometry(double width) {
    final roadW = math.min(width * 0.82, 420.0);
    return ((width - roadW) / 2, roadW / _lanes);
  }

  void _nextTarget() {
    final others = _pool.where((l) => l != _target).toList();
    _target = others[_rnd.nextInt(others.length)];
    _sinceTarget = 2;
    Future.delayed(const Duration(milliseconds: 700), _announce);
  }

  Future<void> _levelDone() async {
    _paused = true;
    if (_level + 1 >= _goals.length) {
      _finished = true;
      _audio.playSfx(Sfx.correct);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      await finishMiniGame(
        context,
        ref,
        islandId: widget.islandId,
        gameId: GamePools.race,
        stars: starsForRun(_mistakes, _goals.fold(0, (a, b) => a + b)),
      );
      return;
    }
    _audio.playSfx(Sfx.unlock);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    _items.clear();
    setState(() {
      _level++;
      _score = 0;
      _mood = MascotMood.idle;
    });
    await showLevelUp(context, _level + 1);
    if (!mounted) return;
    _paused = false;
    _spawnTimer = _spawnEvery;
    _nextTarget();
  }

  @override
  Widget build(BuildContext context) {
    return AdventureScaffold(
      title: 'Harf Rallisi',
      trailing: LevelBadge(level: _level + 1, progress: _score, goal: _goal),
      bottom: Row(
        children: [
          _SteerButton(icon: Icons.arrow_back_rounded, onTap: () => _steer(-1)),
          Expanded(
            child: MascotGuide(
              message: VoiceLines.raceIntro.text,
              audioKey: VoiceLines.raceIntro.key,
              mood: _mood,
              size: 64,
            ),
          ),
          _SteerButton(
            icon: Icons.arrow_forward_rounded,
            onTap: () => _steer(1),
          ),
        ],
      ),
      body: GameFxLayer(
        fx: _fx,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          // Ekranın soluna/sağına dokun ya da kaydır.
          onTapUp: (d) {
            final box =
                _roadKey.currentContext?.findRenderObject() as RenderBox?;
            if (box == null) return;
            final x = box.globalToLocal(d.globalPosition).dx;
            final (left, laneW) = _roadGeometry(box.size.width);
            final carCenter = left + laneW * (_lane + 0.5);
            _steer(x < carCenter ? -1 : 1);
          },
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() > 80) _steer(v < 0 ? -1 : 1);
          },
          child: LayoutBuilder(
            key: _roadKey,
            builder: (context, box) {
              final (left, laneW) = _roadGeometry(box.maxWidth);
              final h = box.maxHeight;
              const carW = 86.0;
              const carH = 120.0;
              const tokenSize = 78.0;
              return ValueListenableBuilder<int>(
                valueListenable: _frame,
                builder: (context, _, child) => Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _RoadPainter(
                          distance: _distance,
                          left: left,
                          laneW: laneW,
                        ),
                      ),
                    ),
                    for (final it in _items)
                      Positioned(
                        key: ValueKey(it.id),
                        left: left + laneW * (it.lane + 0.5) - tokenSize / 2,
                        top: h * it.y - tokenSize / 2,
                        width: tokenSize,
                        height: tokenSize,
                        child: Transform.scale(
                          scale: it.hit ? 1 + it.hitT * 0.6 : 1,
                          child: Opacity(
                            opacity: it.hit ? (1 - it.hitT).clamp(0.0, 1.0) : 1,
                            child: it.view,
                          ),
                        ),
                      ),
                    Positioned(
                      left:
                          left +
                          laneW * (_carX + 0.5) -
                          carW / 2 +
                          (_bump > 0 ? math.sin(_bump * 60) * 6 : 0),
                      top: h * _carY - carH / 2,
                      width: carW,
                      height: carH,
                      child: Transform.rotate(
                        angle: (_lane - _carX) * 0.25,
                        child: child,
                      ),
                    ),
                    if (_showTarget)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: _TargetSign(item: _target, onTap: _announce),
                      )
                    else
                      Positioned(
                        top: 8,
                        right: 8,
                        child: ListenButton(onTap: _announce, size: 58),
                      ),
                  ],
                ),
                child: RepaintBoundary(child: _Car(avatar: _avatar)),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SteerButton extends StatelessWidget {
  const _SteerButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => onTap(),
    child: Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.gold,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.wood, width: 4),
        boxShadow: softShadow(const Color(0x55000000)),
      ),
      child: Icon(icon, color: AppColors.wood, size: 38),
    ),
  );
}

class _TargetSign extends StatelessWidget {
  const _TargetSign({required this.item, required this.onTap});
  final GameItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.fromLTRB(10, 2, 6, 2),
      decoration: BoxDecoration(
        color: const Color(0xFF16A34A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Hedef',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          const SizedBox(width: 6),
          ArabicText(
            item.arabic,
            fontSize: 30,
            height: 1.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          const Icon(Icons.volume_up_rounded, color: Colors.white, size: 26),
        ],
      ),
    ),
  );
}

/// Yoldaki yuvarlak levha.
class _Token extends StatelessWidget {
  const _Token({required this.item});
  final GameItem item;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white,
      border: Border.all(color: const Color(0xFFF59E0B), width: 5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x66000000),
          blurRadius: 6,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ArabicText(
            item.arabic,
            fontSize: 36,
            height: 1.5,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1F2937),
          ),
        ),
      ),
    ),
  );
}

/// Kaşifin arabası: üstten görünüm, ön camda kaşifin yüzü.
class _Car extends StatelessWidget {
  const _Car({required this.avatar});
  final ExplorerAvatar? avatar;

  @override
  Widget build(BuildContext context) {
    final color = avatar == ExplorerAvatar.elif
        ? const Color(0xFFEC4899)
        : const Color(0xFF2563EB);
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(child: CustomPaint(painter: _CarPainter(color))),
        if (avatar != null)
          Align(
            alignment: const Alignment(0, -0.05),
            child: ClipOval(
              child: ExplorerAvatarView(avatar: avatar!, size: 42),
            ),
          ),
      ],
    );
  }
}

class _CarPainter extends CustomPainter {
  const _CarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final tire = Paint()..color = const Color(0xFF1F2937);
    for (final o in [
      Offset(w * 0.02, h * 0.14),
      Offset(w * 0.8, h * 0.14),
      Offset(w * 0.02, h * 0.66),
      Offset(w * 0.8, h * 0.66),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(o.dx, o.dy, w * 0.18, h * 0.2),
          const Radius.circular(5),
        ),
        tire,
      );
    }
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.1, h * 0.04, w * 0.8, h * 0.92),
      Radius.circular(w * 0.3),
    );
    canvas.drawRRect(
      body.shift(const Offset(0, 4)),
      Paint()..color = const Color(0x55000000),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: [Color.lerp(color, Colors.white, 0.35)!, color],
        ).createShader(body.outerRect),
    );
    // Yarış şeridi
    canvas.drawRect(
      Rect.fromLTWH(w * 0.44, h * 0.04, w * 0.12, h * 0.92),
      Paint()..color = const Color(0x88FFFFFF),
    );
    // Ön cam (yüzün arkası)
    canvas.drawCircle(
      Offset(w / 2, h * 0.47),
      w * 0.3,
      Paint()..color = const Color(0xFFBAE6FD),
    );
    // Farlar
    final light = Paint()..color = const Color(0xFFFEF08A);
    canvas.drawCircle(Offset(w * 0.25, h * 0.08), w * 0.07, light);
    canvas.drawCircle(Offset(w * 0.75, h * 0.08), w * 0.07, light);
    // Arka spoiler
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.88, w * 0.84, h * 0.08),
        const Radius.circular(4),
      ),
      Paint()..color = Color.lerp(color, Colors.black, 0.35)!,
    );
  }

  @override
  bool shouldRepaint(_CarPainter old) => old.color != color;
}

/// Kayan yol: çimen, ağaçlar, şerit çizgileri.
class _RoadPainter extends CustomPainter {
  _RoadPainter({
    required this.distance,
    required this.left,
    required this.laneW,
  });

  final double distance;
  final double left;
  final double laneW;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final roadW = laneW * _LetterRaceGameState._lanes;
    final scroll = distance * h;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF4ADE80),
    );
    // Çimen dokusu
    final grass = Paint()..color = const Color(0xFF22C55E);
    for (var i = 0; i < 14; i++) {
      final y = ((i * 97 + scroll) % (h + 40)) - 20;
      canvas.drawCircle(Offset(left * (0.2 + (i % 3) * 0.3), y), 5, grass);
      canvas.drawCircle(
        Offset(w - left * (0.2 + (i % 3) * 0.3), y + 40),
        5,
        grass,
      );
    }
    // Yol ve kaldırım
    final road = Rect.fromLTWH(left, 0, roadW, h);
    canvas.drawRect(road.inflate(8), Paint()..color = Colors.white);
    final curbH = 28.0;
    final curb = Paint()..color = const Color(0xFFEF4444);
    final off = scroll % (curbH * 2);
    for (var y = -curbH * 2 + off; y < h; y += curbH * 2) {
      canvas.drawRect(Rect.fromLTWH(left - 8, y, 8, curbH), curb);
      canvas.drawRect(Rect.fromLTWH(left + roadW, y, 8, curbH), curb);
    }
    canvas.drawRect(road, Paint()..color = const Color(0xFF475569));
    // Şerit çizgileri
    final dash = Paint()
      ..color = const Color(0xFFF8FAFC)
      ..strokeWidth = 5;
    const dashLen = 34.0;
    final doff = scroll % (dashLen * 2);
    for (var l = 1; l < _LetterRaceGameState._lanes; l++) {
      final x = left + laneW * l;
      for (var y = -dashLen * 2 + doff; y < h; y += dashLen * 2) {
        canvas.drawLine(Offset(x, y), Offset(x, y + dashLen), dash);
      }
    }
    // Yol kenarındaki ağaçlar
    for (var i = 0; i < 6; i++) {
      final y = ((i * 170 + scroll * 1.0) % (h + 120)) - 60;
      _tree(canvas, Offset(left / 2, y), i.isEven);
      _tree(canvas, Offset(w - left / 2, y + 85), !i.isEven);
    }
  }

  void _tree(Canvas canvas, Offset c, bool round) {
    if (c.dx < 14) return;
    canvas.drawCircle(
      c.translate(3, 4),
      18,
      Paint()..color = const Color(0x33000000),
    );
    if (round) {
      canvas.drawCircle(c, 18, Paint()..color = const Color(0xFF15803D));
      canvas.drawCircle(
        c.translate(-5, -5),
        8,
        Paint()..color = const Color(0xFF22C55E),
      );
      canvas.drawCircle(
        c.translate(6, 3),
        3,
        Paint()..color = const Color(0xFFEF4444),
      );
    } else {
      canvas.drawCircle(c, 15, Paint()..color = const Color(0xFFF472B6));
      canvas.drawCircle(c, 6, Paint()..color = const Color(0xFFFDE047));
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.distance != distance;
}
