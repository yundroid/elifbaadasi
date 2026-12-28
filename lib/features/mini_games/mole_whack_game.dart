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
import '../../shared/widgets/game_fx.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import 'mini_games_hub_screen.dart';
import 'widgets/game_widgets.dart';

class _Mole {
  _Mole({required this.hole, required this.item, required this.upTime});
  final int hole;
  final GameItem item;

  /// Delikte kalma süresi (saniye).
  final double upTime;
  double t = 0;
  bool bonked = false;
  bool wrong = false;
  double bonkT = 0;

  /// 0 = delikte, 1 = tamamen dışarıda.
  double get rise {
    if (bonked) return (1 - bonkT * 2.5).clamp(0.0, 1.0);
    const pop = 0.18;
    if (t < pop) return Curves.easeOutBack.transform(t / pop);
    if (t > upTime - pop) return ((upTime - t) / pop).clamp(0.0, 1.0);
    return 1;
  }

  bool get gone => t >= upTime || bonkT > 0.45;
}

/// Köstebek Avı: deliklerden harf tabelası tutan köstebekler çıkar. Okunan
/// sesi taşıyan köstebeğe çabucak vur! 3 tur boyunca köstebekler hızlanır,
/// delikler çoğalır.
class MoleWhackGame extends ConsumerStatefulWidget {
  const MoleWhackGame({super.key, required this.islandId});
  final String islandId;

  @override
  ConsumerState<MoleWhackGame> createState() => _MoleWhackGameState();
}

class _MoleWhackGameState extends ConsumerState<MoleWhackGame>
    with SingleTickerProviderStateMixin {
  final _rnd = math.Random();
  final _fx = GameFx();
  final _frame = ValueNotifier<int>(0);
  late final Ticker _ticker;
  late final AudioService _audio;
  late final AgeMode _mode;
  late final List<GameItem> _pool;

  final List<_Mole> _moles = [];
  Duration _last = Duration.zero;
  double _spawnTimer = 0;
  int _sinceTarget = 0;

  late GameItem _target;
  int _stage = 0;
  int _score = 0;
  int _mistakes = 0;
  int _streak = 0;
  bool _paused = true;
  bool _finished = false;
  MascotMood _mood = MascotMood.idle;

  bool get _big => _mode == AgeMode.big;
  List<int> get _goals => _big ? const [8, 10, 12] : const [6, 7, 8];
  int get _goal => _goals[_stage];
  int get _holes => _stage == 0 ? 6 : 9;
  double get _upTime =>
      (_big ? const [1.7, 1.35, 1.05] : const [2.4, 2.0, 1.7])[_stage];
  double get _spawnEvery =>
      (_big ? const [0.75, 0.6, 0.5] : const [1.0, 0.85, 0.75])[_stage];
  int get _maxUp => _stage + 2;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _mode = ref.read(progressProvider).ageMode;
    // Köstebeklerin tabelası küçük: harf ve kısa heceler.
    _pool = GamePools.items(CurriculumRepository.island(widget.islandId))
        .where((i) => i.kind != GameItemKind.word)
        .toList();
    _target = _pool[_rnd.nextInt(_pool.length)];
    _audio.prefetch(_pool.map((i) => i.assetPath));
    _ticker = createTicker(_tick)..start();
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      _paused = false;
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
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    if (_finished) return;
    if (!_paused) {
      _spawnTimer += dt;
      if (_spawnTimer >= _spawnEvery) {
        _spawnTimer = 0;
        _spawn();
      }
    }
    for (final m in _moles) {
      if (m.bonked) {
        m.bonkT += dt;
      } else {
        m.t += dt;
      }
    }
    _moles.removeWhere((m) => m.gone);
    _frame.value++;
  }

  void _spawn() {
    if (_moles.length >= _maxUp) return;
    final busy = {for (final m in _moles) m.hole};
    final free = [
      for (var h = 0; h < _holes; h++)
        if (!busy.contains(h)) h,
    ];
    if (free.isEmpty) return;
    final targetUp = _moles.any((m) => m.item == _target && !m.bonked);
    final isTarget =
        !targetUp && (_sinceTarget >= 2 || _rnd.nextDouble() < 0.4);
    GameItem item;
    if (isTarget) {
      item = _target;
      _sinceTarget = 0;
    } else {
      final similar = GamePools.similar(_target, _pool);
      final others = _pool
          .where((i) => i != _target && i.kind == _target.kind)
          .toList();
      final list = others.isNotEmpty
          ? others
          : _pool.where((i) => i != _target).toList();
      item =
          similar.isNotEmpty &&
              _rnd.nextDouble() < (_big ? 0.5 : 0.2) + _stage * 0.1
          ? similar[_rnd.nextInt(similar.length)]
          : list[_rnd.nextInt(list.length)];
      _sinceTarget++;
    }
    _moles.add(
      _Mole(
        hole: free[_rnd.nextInt(free.length)],
        item: item,
        upTime: _upTime * (0.9 + _rnd.nextDouble() * 0.25),
      ),
    );
  }

  void _whack(_Mole m, Offset global) {
    if (m.bonked || _paused || _finished || m.rise < 0.4) return;
    m.bonked = true;
    final notifier = ref.read(progressProvider.notifier);
    if (m.item == _target) {
      _audio.playSfx(Sfx.pop);
      notifier.recordAnswer(correct: true);
      _fx.celebrate(global: global, streak: ++_streak);
      setState(() {
        _score++;
        _mood = MascotMood.happy;
      });
      if (_score >= _goal) {
        _stageDone();
      } else {
        _nextTarget();
      }
    } else {
      m.wrong = true;
      _audio.playSfx(Sfx.wrong);
      notifier.recordAnswer(correct: false, unitId: _target.id);
      _streak = 0;
      setState(() {
        _mistakes++;
        _mood = MascotMood.oops;
      });
    }
  }

  void _nextTarget() {
    // Hedef her 2 vuruşta bir değişir: aynı sesi biraz daha dinlesin.
    if (_score.isOdd) return;
    final others = _pool.where((l) => l != _target).toList();
    _target = others[_rnd.nextInt(others.length)];
    _sinceTarget = 2;
    Future.delayed(const Duration(milliseconds: 600), _announce);
  }

  Future<void> _stageDone() async {
    _paused = true;
    if (_stage + 1 >= _goals.length) {
      _finished = true;
      _audio.playSfx(Sfx.correct);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      await finishMiniGame(
        context,
        ref,
        islandId: widget.islandId,
        gameId: GamePools.mole,
        stars: starsForRun(_mistakes, _goals.fold(0, (a, b) => a + b)),
      );
      return;
    }
    _audio.playSfx(Sfx.unlock);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    _moles.clear();
    setState(() {
      _stage++;
      _score = 0;
      _mood = MascotMood.idle;
    });
    await showLevelUp(context, _stage + 1);
    if (!mounted) return;
    _paused = false;
    final others = _pool.where((l) => l != _target).toList();
    _target = others[_rnd.nextInt(others.length)];
    _announce();
  }

  @override
  Widget build(BuildContext context) {
    return AdventureScaffold(
      fx: _fx,
      title: 'Köstebek Avı',
      background: OceanBackgroundStyle.sand,
      trailing: LevelBadge(level: _stage + 1, progress: _score, goal: _goal),
      bottom: Row(
        children: [
          Expanded(
            child: MascotGuide(
              message: VoiceLines.moleIntro.text,
              audioKey: VoiceLines.moleIntro.key,
              mood: _mood,
              size: 72,
            ),
          ),
          ListenButton(onTap: _announce, size: 64),
        ],
      ),
      body: Column(
        children: [
          // Hedef tabelası (Usta modun son turunda yalnızca ses).
          if (!_big || _stage < 2)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: _TargetBoard(item: _target, onTap: _announce),
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                const cols = 3;
                final rows = (_holes / cols).ceil();
                final cellW = box.maxWidth / cols;
                final cellH = box.maxHeight / rows;
                return Stack(
                  children: [
                    const Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(painter: _LawnPainter()),
                      ),
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: _frame,
                      builder: (context, _, _) => Stack(
                        children: [
                          for (var h = 0; h < _holes; h++)
                            Positioned(
                              left: (h % cols) * cellW,
                              top: (h ~/ cols) * cellH,
                              width: cellW,
                              height: cellH,
                              child: _HoleView(
                                mole: _moles
                                    .where((m) => m.hole == h)
                                    .firstOrNull,
                                onWhack: _whack,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetBoard extends StatelessWidget {
  const _TargetBoard({required this.item, required this.onTap});
  final GameItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.woodLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.wood, width: 4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Bunu vur:',
            style: TextStyle(
              color: AppColors.sand,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(width: 10),
          ArabicText(
            item.arabic,
            fontSize: 36,
            height: 1.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          const SizedBox(width: 6),
          const Icon(Icons.volume_up_rounded, color: AppColors.sand, size: 28),
        ],
      ),
    ),
  );
}

class _HoleView extends StatelessWidget {
  const _HoleView({required this.mole, required this.onWhack});
  final _Mole? mole;
  final void Function(_Mole, Offset) onWhack;

  @override
  Widget build(BuildContext context) {
    final m = mole;
    return LayoutBuilder(
      builder: (context, box) {
        final w = math.min(box.maxWidth * 0.86, 130.0);
        final holeH = w * 0.32;
        final moleH = w * 1.05;
        final holeTop = box.maxHeight * 0.62;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Delik
            Positioned(
              top: holeTop,
              width: w,
              height: holeH,
              child: const CustomPaint(painter: _HolePainter()),
            ),
            if (m != null)
              // Köstebek: deliğin ağzından yukarı çıkar, ağzın altı kırpılır.
              Positioned(
                top: holeTop + holeH * 0.5 - moleH,
                width: w,
                height: moleH,
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Transform.translate(
                      offset: Offset(0, moleH * (1 - m.rise)),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) => onWhack(m, d.globalPosition),
                        child: SizedBox(
                          width: w,
                          height: moleH,
                          child: _MoleView(mole: m),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            // Deliğin ön dudağı köstebeğin önünde kalır.
            Positioned(
              top: holeTop + holeH * 0.5,
              width: w,
              height: holeH * 0.5,
              child: const CustomPaint(painter: _HoleLipPainter()),
            ),
          ],
        );
      },
    );
  }
}

class _MoleView extends StatelessWidget {
  const _MoleView({required this.mole});
  final _Mole mole;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _MolePainter(
              dizzy: mole.bonked && !mole.wrong,
              sad: mole.wrong,
            ),
          ),
        ),
        // Tabela
        Align(
          alignment: const Alignment(0, 0.55),
          child: FractionallySizedBox(
            widthFactor: 0.72,
            heightFactor: 0.36,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: mole.wrong
                    ? const Color(0xFFFECACA)
                    : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF92400E), width: 3),
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ArabicText(
                      mole.item.arabic,
                      fontSize: 34,
                      height: 1.45,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (mole.bonked && !mole.wrong)
          Align(
            alignment: const Alignment(0.7, -0.9),
            child: Transform.rotate(
              angle: -0.8 + mole.bonkT * 4,
              child: const Text('🔨', style: TextStyle(fontSize: 38)),
            ),
          ),
      ],
    );
  }
}

class _MolePainter extends CustomPainter {
  const _MolePainter({required this.dizzy, required this.sad});
  final bool dizzy;
  final bool sad;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fur = Paint()..color = const Color(0xFF8B5A2B);
    final belly = Paint()..color = const Color(0xFFD6A77A);
    // Gövde
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.16, h * 0.08, w * 0.68, h * 0.95),
      topLeft: Radius.circular(w * 0.34),
      topRight: Radius.circular(w * 0.34),
    );
    canvas.drawRRect(body, fur);
    canvas.drawOval(
      Rect.fromLTWH(w * 0.28, h * 0.42, w * 0.44, h * 0.6),
      belly,
    );
    // Kulaklar
    canvas.drawCircle(Offset(w * 0.24, h * 0.14), w * 0.07, fur);
    canvas.drawCircle(Offset(w * 0.76, h * 0.14), w * 0.07, fur);
    // Gözler
    final eyeY = h * 0.22;
    for (final x in [0.39, 0.61]) {
      final c = Offset(w * x, eyeY);
      if (dizzy) {
        final p = Paint()
          ..color = Colors.black
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(c.translate(-5, -5), c.translate(5, 5), p);
        canvas.drawLine(c.translate(-5, 5), c.translate(5, -5), p);
      } else {
        canvas.drawCircle(c, w * 0.055, Paint()..color = Colors.white);
        canvas.drawCircle(
          c.translate(1, 1),
          w * 0.03,
          Paint()..color = Colors.black,
        );
      }
    }
    // Burun ve ağız
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.3),
        width: w * 0.16,
        height: w * 0.11,
      ),
      Paint()..color = const Color(0xFFF472B6),
    );
    final mouth = Paint()
      ..color = const Color(0xFF3F2A1D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w / 2, h * (sad ? 0.38 : 0.33)),
        width: w * 0.16,
        height: w * 0.08,
      ),
      sad ? math.pi : 0,
      math.pi,
      false,
      mouth,
    );
    // Dişler
    if (!sad) {
      canvas.drawRect(
        Rect.fromLTWH(w * 0.47, h * 0.36, w * 0.06, h * 0.035),
        Paint()..color = Colors.white,
      );
    }
    // Patiler tabelayı tutar
    canvas.drawCircle(Offset(w * 0.17, h * 0.58), w * 0.07, belly);
    canvas.drawCircle(Offset(w * 0.83, h * 0.58), w * 0.07, belly);
  }

  @override
  bool shouldRepaint(_MolePainter old) => old.dizzy != dizzy || old.sad != sad;
}

class _HolePainter extends CustomPainter {
  const _HolePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawOval(r.inflate(4), Paint()..color = const Color(0xFF92400E));
    canvas.drawOval(r, Paint()..color = const Color(0xFF3F2A1D));
  }

  @override
  bool shouldRepaint(_HolePainter old) => false;
}

class _HoleLipPainter extends CustomPainter {
  const _HoleLipPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Deliğin alt yarısı: toprak dudak.
    final r = Rect.fromLTWH(
      -4,
      -size.height - 4,
      size.width + 8,
      size.height * 2 + 8,
    );
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawArc(
      r,
      0,
      math.pi,
      false,
      Paint()
        ..color = const Color(0xFFB45309)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HoleLipPainter old) => false;
}

class _LawnPainter extends CustomPainter {
  const _LawnPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(8),
        const Radius.circular(28),
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF86EFAC), Color(0xFF22C55E)],
        ).createShader(Offset.zero & size),
    );
    final tuft = Paint()
      ..color = const Color(0xFF15803D)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final rnd = math.Random(7);
    for (var i = 0; i < 40; i++) {
      final p = Offset(
        20 + rnd.nextDouble() * (size.width - 40),
        20 + rnd.nextDouble() * (size.height - 40),
      );
      canvas.drawLine(p, p.translate(-3, -7), tuft);
      canvas.drawLine(p, p.translate(3, -7), tuft);
    }
    const flowers = [Color(0xFFFDE047), Color(0xFFF472B6), Colors.white];
    for (var i = 0; i < 12; i++) {
      final p = Offset(
        20 + rnd.nextDouble() * (size.width - 40),
        20 + rnd.nextDouble() * (size.height - 40),
      );
      canvas.drawCircle(p, 4, Paint()..color = flowers[i % 3]);
    }
  }

  @override
  bool shouldRepaint(_LawnPainter old) => false;
}
