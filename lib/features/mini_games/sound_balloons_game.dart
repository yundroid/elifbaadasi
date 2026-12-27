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
import '../../shared/widgets/game_fx.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import 'mini_games_hub_screen.dart';
import 'widgets/game_widgets.dart';

class _Balloon {
  _Balloon({
    required this.id,
    required this.item,
    required this.x,
    required this.color,
    required this.speed,
    required this.wobblePhase,
  });

  final int id;
  final GameItem item;

  /// 0..1 yatay konum.
  final double x;
  final Color color;

  /// ekran yüksekliği / saniye
  final double speed;
  final double wobblePhase;

  /// 0 = ekranın altı, 1 = üstü
  double y = -0.15;
  double popT = -1; // >=0 patlama animasyonu
  double shakeT = -1; // >=0 yanlış seçim sallantısı
  bool missed = false; // hedef balon kaçırıldı mı (usta mod)

  /// Her karede yeniden kurulmasın diye balonun görünümü bir kez oluşturulur.
  late final Widget view = RepaintBoundary(child: _BalloonView(balloon: this));

  bool get popping => popT >= 0;
}

/// Ses Balonları: yukarı süzülen balonlardan okunan sesi bul ve patlat.
/// 3 seviye: her seviyede daha çok balon, daha hızlı ve daha benzer
/// çeldiriciler.
class SoundBalloonsGame extends ConsumerStatefulWidget {
  const SoundBalloonsGame({super.key, required this.islandId});
  final String islandId;

  @override
  ConsumerState<SoundBalloonsGame> createState() => _SoundBalloonsGameState();
}

class _SoundBalloonsGameState extends ConsumerState<SoundBalloonsGame>
    with SingleTickerProviderStateMixin {
  static const _colors = [
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFFA855F7),
    Color(0xFFEC4899),
  ];

  final _rnd = math.Random();
  late final Ticker _ticker;
  late final AudioService _audio;
  final _fx = GameFx();
  int _fxStreak = 0;
  late final List<GameItem> _pool;
  late final AgeMode _mode;

  /// Balonların konumu her karede değişir; yalnızca oyun alanı yeniden
  /// çizilsin diye ayrı bir bildirici kullanılır.
  final _frame = ValueNotifier<int>(0);
  final List<_Balloon> _balloons = [];
  Duration _lastTick = Duration.zero;
  double _spawnTimer = 0;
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
  List<int> get _goals => _big ? const [8, 10, 12] : const [5, 6, 7];
  int get _goal => _goals[_level];
  int get _totalGoal => _goals.fold(0, (a, b) => a + b);

  double get _spawnEvery {
    final base = _big ? 0.85 : 1.3;
    return math.max(0.5, base - _level * 0.15 - (_big ? _score * 0.02 : 0));
  }

  double get _speedBoost => 1 + _level * 0.2 + (_big ? _score * 0.03 : 0);

  /// Benzer çeldirici olasılığı seviyeyle artar.
  double get _similarChance => (_big ? 0.45 : 0.15) + _level * 0.15;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _mode = ref.read(progressProvider).ageMode;
    final island = CurriculumRepository.island(widget.islandId);
    _pool = GamePools.items(island);
    _audio.prefetch(_pool.map((i) => i.assetPath));
    _target = _pool[_rnd.nextInt(_pool.length)];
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
    final dt = ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;
    if (_finished) return;

    if (!_paused) {
      _spawnTimer += dt;
      if (_spawnTimer >= _spawnEvery) {
        _spawnTimer = 0;
        _spawn();
      }
    }

    var moodChanged = false;
    for (final b in _balloons) {
      if (b.popping) {
        b.popT += dt * 3;
      } else {
        b.y += b.speed * _speedBoost * dt;
        // Usta mod: hedef balonu kaçırmak da hata sayılır.
        if (_big && !b.missed && b.y > 1.05 && b.item == _target) {
          b.missed = true;
          _mistakes++;
          _mood = MascotMood.oops;
          moodChanged = true;
          _sinceTarget = 2;
        }
      }
      if (b.shakeT >= 0) {
        b.shakeT += dt * 2.5;
        if (b.shakeT > 1) b.shakeT = -1;
      }
    }
    _balloons.removeWhere((b) => b.y > 1.2 || b.popT > 1);
    _frame.value++;
    if (moodChanged) setState(() {});
  }

  /// Hedefle aynı türden diğer öğeler (Eğlence Adası'nda harf/hece/kelime
  /// karışmasın diye).
  List<GameItem> get _distractors {
    final same = _pool
        .where((i) => i != _target && i.kind == _target.kind)
        .toList();
    return same.isNotEmpty ? same : _pool.where((i) => i != _target).toList();
  }

  void _spawn() {
    final mustTarget = _sinceTarget >= 2;
    final isTarget = mustTarget || _rnd.nextDouble() < 0.35;
    GameItem item;
    if (isTarget) {
      item = _target;
      _sinceTarget = 0;
    } else {
      // Çeldiricilerin bir kısmı hedefe benzer (ikiz harf, aynı harfin başka
      // harekesi...). Seviye arttıkça daha çok.
      final similar = GamePools.similar(_target, _pool);
      if (similar.isNotEmpty && _rnd.nextDouble() < _similarChance) {
        item = similar[_rnd.nextInt(similar.length)];
      } else {
        final others = _distractors;
        item = others[_rnd.nextInt(others.length)];
      }
      _sinceTarget++;
    }
    // Üst üste binmesin diye son balonlardan uzak bir x seç.
    var x = 0.12 + _rnd.nextDouble() * 0.76;
    for (var tries = 0; tries < 6; tries++) {
      final clash = _balloons.any((b) => b.y < 0.25 && (b.x - x).abs() < 0.2);
      if (!clash) break;
      x = 0.12 + _rnd.nextDouble() * 0.76;
    }
    _balloons.add(
      _Balloon(
        id: _nextId++,
        item: item,
        x: x,
        color: _colors[_rnd.nextInt(_colors.length)],
        speed: _mode.balloonSpeed * (0.85 + _rnd.nextDouble() * 0.3),
        wobblePhase: _rnd.nextDouble() * math.pi * 2,
      ),
    );
  }

  void _tap(_Balloon b, [Offset? at]) {
    if (b.popping || _finished || _paused) return;
    if (b.item == _target) {
      b.popT = 0;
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
      b.shakeT = 0;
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
    _sinceTarget = 2; // bir sonraki balon hedef olsun
    Future.delayed(const Duration(milliseconds: 500), _announce);
  }

  Future<void> _levelDone() async {
    if (_level + 1 >= _goals.length) {
      await _finish();
      return;
    }
    _paused = true;
    _audio.playSfx(Sfx.unlock);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    _balloons.clear();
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

  Future<void> _finish() async {
    _finished = true;
    _audio.playSfx(Sfx.correct);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    await finishMiniGame(
      context,
      ref,
      islandId: widget.islandId,
      gameId: CurriculumRepository.gameBalloons,
      stars: starsForRun(_mistakes, _totalGoal),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdventureScaffold(
      fx: _fx,
      title: 'Ses Balonları',
      trailing: LevelBadge(level: _level + 1, progress: _score, goal: _goal),
      bottom: Row(
        children: [
          Expanded(
            child: MascotGuide(
              message: VoiceLines.balloonsIntro.text,
              audioKey: VoiceLines.balloonsIntro.key,
              mood: _mood,
              size: 80,
            ),
          ),
          // Hedefi tekrar dinle
          GestureDetector(
            onTap: _announce,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.sand,
                borderRadius: AppRadii.cardRadius,
                border: Border.all(color: AppColors.woodLight, width: 4),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.volume_up_rounded,
                    color: AppColors.oceanDeep,
                    size: 34,
                  ),
                  // Usta modun ilk seviyesinde ad yardımı; sonra yalnızca ses.
                  if (_big && _level == 0) ...[
                    const SizedBox(width: 6),
                    Text(
                      _target.label,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          const bw = 92.0;
          const bh = 116.0;
          return ValueListenableBuilder<int>(
            valueListenable: _frame,
            builder: (context, _, _) => Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                for (final b in _balloons)
                  Positioned(
                    key: ValueKey(b.id),
                    left:
                        b.x * box.maxWidth -
                        bw / 2 +
                        math.sin(b.y * 8 + b.wobblePhase) * 10 +
                        (b.shakeT >= 0
                            ? math.sin(b.shakeT * math.pi * 8) * 10
                            : 0),
                    top: box.maxHeight * (1 - b.y) - bh / 2,
                    width: bw,
                    height: bh + 40,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) => _tap(b, d.globalPosition),
                      child: b.popping
                          ? CustomPaint(painter: _PopPainter(b.popT, b.color))
                          : b.view,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BalloonView extends StatelessWidget {
  const _BalloonView({required this.balloon});
  final _Balloon balloon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${balloon.item.label} balonu',
      child: CustomPaint(
        painter: _BalloonPainter(balloon.color),
        child: Align(
          alignment: const Alignment(0, -0.45),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ArabicText(
                balloon.item.arabic,
                fontSize: balloon.item.kind == GameItemKind.letter ? 44 : 36,
                height: 1.4,
                color: Colors.white,
                fontWeight: FontWeight.w700,
                shadows: const [
                  Shadow(color: Color(0x66000000), offset: Offset(0, 2)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BalloonPainter extends CustomPainter {
  _BalloonPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final bodyH = size.height * 0.72;
    final body = Rect.fromLTWH(0, 0, w, bodyH);
    canvas.drawOval(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 0.9,
          colors: [
            Color.lerp(color, Colors.white, 0.45)!,
            color,
            Color.lerp(color, Colors.black, 0.2)!,
          ],
        ).createShader(body),
    );
    // Düğüm
    final knot = Path()
      ..moveTo(w / 2 - 6, bodyH - 1)
      ..lineTo(w / 2 + 6, bodyH - 1)
      ..lineTo(w / 2, bodyH + 8)
      ..close();
    canvas.drawPath(
      knot,
      Paint()..color = Color.lerp(color, Colors.black, 0.2)!,
    );
    // İp
    final string = Path()..moveTo(w / 2, bodyH + 8);
    string.cubicTo(
      w / 2 - 10,
      bodyH + 20,
      w / 2 + 10,
      bodyH + 32,
      w / 2,
      size.height,
    );
    canvas.drawPath(
      string,
      Paint()
        ..color = const Color(0xAAFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Parlama
    canvas.drawOval(
      Rect.fromLTWH(w * 0.2, bodyH * 0.12, w * 0.18, bodyH * 0.2),
      Paint()..color = const Color(0x88FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_BalloonPainter old) => old.color != color;
}

class _PopPainter extends CustomPainter {
  _PopPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.36);
    final paint = Paint()
      ..color = color.withValues(alpha: (1 - t).clamp(0.0, 1.0));
    for (var i = 0; i < 10; i++) {
      final a = i / 10 * math.pi * 2;
      final r = 10 + t * 60;
      canvas.drawCircle(
        c + Offset(math.cos(a) * r, math.sin(a) * r),
        6 * (1 - t) + 1,
        paint,
      );
    }
    canvas.drawCircle(
      c,
      20 + t * 30,
      Paint()
        ..color = AppColors.goldLight.withValues(alpha: (1 - t) * 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(_PopPainter old) => old.t != t;
}
