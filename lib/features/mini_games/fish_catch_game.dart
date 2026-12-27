import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../data/curriculum_data.dart';
import '../../data/game_pools.dart';
import '../../data/voice_lines.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/game_fx.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import 'mini_games_hub_screen.dart';
import 'widgets/game_widgets.dart';

class _Fish {
  _Fish({
    required this.id,
    required this.item,
    required this.lane,
    required this.dir,
    required this.speed,
    required this.color,
  });

  final int id;
  final GameItem item;
  final int lane;

  /// 1 = soldan sağa, -1 = sağdan sola.
  final int dir;

  /// ekran genişliği / saniye
  final double speed;
  final Color color;

  /// 0..1 yatay konum (ekran dışından girer).
  late double x = dir > 0 ? -0.12 : 1.12;
  double caughtT = -1; // >=0 oltaya takılma animasyonu
  double shakeT = -1;

  late final Widget view = RepaintBoundary(
    child: CustomPaint(
      painter: _FishPainter(color: color, flip: dir < 0),
      child: Center(
        child: Padding(
          padding: EdgeInsets.only(
            left: dir > 0 ? 0 : 26,
            right: dir > 0 ? 26 : 0,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ArabicText(
              item.arabic,
              fontSize: 34,
              height: 1.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F2937),
            ),
          ),
        ),
      ),
    ),
  );

  bool get caught => caughtT >= 0;
}

/// Balık Avı: balıklar harf/hece/kelime taşıyarak yüzer; okunan sesi taşıyan
/// balığa dokunup yakala. 3 seviye: her seviyede daha çok şerit, daha hızlı
/// balık ve daha benzer çeldiriciler.
class FishCatchGame extends ConsumerStatefulWidget {
  const FishCatchGame({super.key, required this.islandId});
  final String islandId;

  @override
  ConsumerState<FishCatchGame> createState() => _FishCatchGameState();
}

class _FishCatchGameState extends ConsumerState<FishCatchGame>
    with SingleTickerProviderStateMixin {
  static const _colors = [
    Color(0xFFFB923C),
    Color(0xFFFACC15),
    Color(0xFF38BDF8),
    Color(0xFFF472B6),
    Color(0xFFA3E635),
    Color(0xFFC084FC),
  ];

  final _rnd = math.Random();
  late final Ticker _ticker;
  late final AudioService _audio;
  final _fx = GameFx();
  int _fxStreak = 0;
  late final List<GameItem> _pool;
  late final AgeMode _mode;
  final _frame = ValueNotifier<int>(0);
  final List<_Fish> _fish = [];
  Duration _lastTick = Duration.zero;
  double _spawnTimer = 0;
  double _time = 0;
  int _nextId = 0;
  int _sinceTarget = 0;

  late GameItem _target;
  int _level = 0;
  int _score = 0;
  int _mistakes = 0;
  bool _paused = true;
  bool _finished = false;
  MascotMood _mood = MascotMood.idle;

  bool get _big => _mode == AgeMode.big;
  List<int> get _goals => _big ? const [6, 8, 10] : const [4, 5, 6];
  int get _goal => _goals[_level];
  int get _lanes => 3 + _level.clamp(0, 1);
  double get _speed => (_big ? 0.16 : 0.1) * (1 + _level * 0.25);
  double get _spawnEvery => (_big ? 1.1 : 1.6) - _level * 0.15;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _mode = ref.read(progressProvider).ageMode;
    _pool = GamePools.items(CurriculumRepository.island(widget.islandId));
    _audio.prefetch(_pool.map((i) => i.assetPath));
    _target = _pool[_rnd.nextInt(_pool.length)];
    _ticker = createTicker(_tick)..start();
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      _paused = false;
      _spawnTimer = _spawnEvery; // ilk balık hemen gelsin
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

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;
    _time += dt;
    if (_finished) return;
    if (!_paused) {
      _spawnTimer += dt;
      if (_spawnTimer >= _spawnEvery) {
        _spawnTimer = 0;
        _spawn();
      }
    }
    for (final f in _fish) {
      if (f.caught) {
        f.caughtT += dt * 2;
      } else {
        f.x += f.dir * f.speed * dt;
      }
      if (f.shakeT >= 0) {
        f.shakeT += dt * 2.5;
        if (f.shakeT > 1) f.shakeT = -1;
      }
    }
    _fish.removeWhere((f) => f.x < -0.3 || f.x > 1.3 || f.caughtT > 1);
    _frame.value++;
  }

  void _spawn() {
    // Boş bir şerit seç.
    final busy = {
      for (final f in _fish)
        if ((f.dir > 0 && f.x < 0.25) || (f.dir < 0 && f.x > 0.75)) f.lane,
    };
    final free = [
      for (var l = 0; l < _lanes; l++)
        if (!busy.contains(l)) l,
    ];
    if (free.isEmpty) return;
    final lane = free[_rnd.nextInt(free.length)];

    final isTarget = _sinceTarget >= 2 || _rnd.nextDouble() < 0.33;
    GameItem item;
    if (isTarget) {
      item = _target;
      _sinceTarget = 0;
    } else {
      final similar = GamePools.similar(_target, _pool);
      final sameKind = _pool
          .where((i) => i != _target && i.kind == _target.kind)
          .toList();
      final others = sameKind.isNotEmpty
          ? sameKind
          : _pool.where((i) => i != _target).toList();
      item =
          similar.isNotEmpty &&
              _rnd.nextDouble() < (_big ? 0.4 : 0.15) + _level * 0.15
          ? similar[_rnd.nextInt(similar.length)]
          : others[_rnd.nextInt(others.length)];
      _sinceTarget++;
    }
    _fish.add(
      _Fish(
        id: _nextId++,
        item: item,
        lane: lane,
        dir: lane.isEven ? 1 : -1,
        speed: _speed * (0.85 + _rnd.nextDouble() * 0.3),
        color: _colors[_rnd.nextInt(_colors.length)],
      ),
    );
  }

  void _tap(_Fish f, [Offset? at]) {
    if (f.caught || _finished || _paused) return;
    if (f.item == _target) {
      f.caughtT = 0;
      _audio.playSfx(Sfx.pop);
      ref.read(progressProvider.notifier).recordAnswer(correct: true);
      _fx.celebrate(global: at, streak: ++_fxStreak);
      setState(() {
        _score++;
        _mood = MascotMood.happy;
      });
      if (_score >= _goal) {
        _levelDone();
        return;
      }
      _nextTarget();
    } else {
      f.shakeT = 0;
      _audio.playSfx(Sfx.wrong);
      ref
          .read(progressProvider.notifier)
          .recordAnswer(correct: false, unitId: _target.id);
      _fxStreak = 0;
      setState(() {
        _mistakes++;
        _mood = MascotMood.oops;
      });
    }
  }

  void _nextTarget() {
    final others = _pool.where((l) => l != _target).toList();
    _target = others[_rnd.nextInt(others.length)];
    _sinceTarget = 2;
    Future.delayed(const Duration(milliseconds: 500), _announce);
  }

  Future<void> _levelDone() async {
    if (_level + 1 >= _goals.length) {
      _finished = true;
      _audio.playSfx(Sfx.correct);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      await finishMiniGame(
        context,
        ref,
        islandId: widget.islandId,
        gameId: GamePools.fish,
        stars: starsForRun(_mistakes, _goals.fold(0, (a, b) => a + b)),
      );
      return;
    }
    _paused = true;
    _audio.playSfx(Sfx.unlock);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    _fish.clear();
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
      fx: _fx,
      title: 'Balık Avı',
      trailing: LevelBadge(level: _level + 1, progress: _score, goal: _goal),
      bottom: Row(
        children: [
          Expanded(
            child: MascotGuide(
              message: VoiceLines.fishIntro.text,
              audioKey: VoiceLines.fishIntro.key,
              mood: _mood,
              size: 80,
            ),
          ),
          ListenButton(onTap: _announce, size: 64),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          const fw = 120.0;
          const fh = 76.0;
          final top = 24.0;
          final laneH = (box.maxHeight - top - 20) / _lanes;
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              // Deniz tabanı: yosunlar ve kum (sabit).
              const Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _SeabedPainter()),
                ),
              ),
              Positioned.fill(
                child: ValueListenableBuilder<int>(
                  valueListenable: _frame,
                  builder: (context, _, _) => Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final f in _fish)
                        Positioned(
                          key: ValueKey(f.id),
                          left:
                              f.x * box.maxWidth -
                              fw / 2 +
                              (f.shakeT >= 0
                                  ? math.sin(f.shakeT * math.pi * 8) * 8
                                  : 0),
                          top:
                              top +
                              laneH * (f.lane + 0.5) -
                              fh / 2 +
                              math.sin(_time * 3 + f.id) * 5 -
                              (f.caught ? f.caughtT * box.maxHeight * 0.6 : 0),
                          width: fw,
                          height: fh,
                          child: Opacity(
                            opacity: f.caught
                                ? (1 - f.caughtT).clamp(0.0, 1.0)
                                : 1,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (d) => _tap(f, d.globalPosition),
                              child: f.view,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FishPainter extends CustomPainter {
  const _FishPainter({required this.color, required this.flip});
  final Color color;
  final bool flip;

  @override
  void paint(Canvas canvas, Size size) {
    if (flip) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final w = size.width;
    final h = size.height;
    final body = Rect.fromLTWH(w * 0.04, h * 0.06, w * 0.76, h * 0.88);
    // Kuyruk (solda, balık sağa yüzüyor)
    final tail = Path()
      ..moveTo(w * 0.12, h / 2)
      ..lineTo(0, h * 0.12)
      ..lineTo(0, h * 0.88)
      ..close();
    final dark = Color.lerp(color, Colors.black, 0.25)!;
    canvas.drawPath(tail, Paint()..color = dark);
    // Yüzgeç
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.35, h * 0.1)
        ..quadraticBezierTo(w * 0.45, -h * 0.12, w * 0.6, h * 0.1)
        ..close(),
      Paint()..color = dark,
    );
    canvas.drawOval(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.3, -0.4),
          colors: [Color.lerp(color, Colors.white, 0.6)!, color],
        ).createShader(body),
    );
    // Yazının okunacağı açık karın
    canvas.drawOval(
      Rect.fromLTWH(w * 0.16, h * 0.18, w * 0.5, h * 0.64),
      Paint()..color = const Color(0xDDFFFFFF),
    );
    // Göz
    canvas.drawCircle(
      Offset(w * 0.72, h * 0.38),
      h * 0.1,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(w * 0.74, h * 0.38),
      h * 0.05,
      Paint()..color = Colors.black,
    );
    // Ağız
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.78, h * 0.6), width: 8, height: 6),
      0,
      math.pi,
      false,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_FishPainter old) => false;
}

class _SeabedPainter extends CustomPainter {
  const _SeabedPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(0, h)
        ..lineTo(0, h - 18)
        ..quadraticBezierTo(w * 0.25, h - 30, w * 0.5, h - 16)
        ..quadraticBezierTo(w * 0.75, h - 4, w, h - 22)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = const Color(0xFFFDE68A),
    );
    final weed = Paint()
      ..color = const Color(0xAA16A34A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final x in [0.08, 0.15, 0.82, 0.9, 0.5]) {
      final p = Path()..moveTo(w * x, h - 14);
      p.quadraticBezierTo(w * x - 12, h - 50, w * x + 4, h - 80);
      canvas.drawPath(p, weed);
    }
    final bubble = Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final o in const [
      Offset(0.2, 0.3),
      Offset(0.7, 0.55),
      Offset(0.45, 0.15),
      Offset(0.9, 0.35),
    ]) {
      canvas.drawCircle(Offset(w * o.dx, h * o.dy), 6, bubble);
    }
  }

  @override
  bool shouldRepaint(_SeabedPainter old) => false;
}
