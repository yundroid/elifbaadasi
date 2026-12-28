import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/game_levels.dart';
import '../../data/game_pools.dart';
import '../../data/voice_lines.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/ambient_clock.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import 'mini_games_hub_screen.dart';
import '../../shared/widgets/game_fx.dart';
import 'widgets/game_widgets.dart';

/// Tahtadaki bir şeker.
class MatchTile {
  MatchTile(this.id, this.kind);
  final int id;
  int kind;
  bool popping = false;

  /// Yeni düşen şeker: ilk karede tahtanın üstünden başlar.
  int fallFrom = 0;
}

/// Saf üçlü-eşleştirme tahtası (test edilebilir).
class MatchBoard {
  MatchBoard(this.rows, this.cols, this.kinds, this.rnd) {
    fill();
  }

  final int rows;
  final int cols;
  final int kinds;
  final math.Random rnd;
  late List<List<MatchTile?>> grid;
  int _nextId = 0;

  MatchTile? at(int r, int c) => grid[r][c];

  MatchTile _newTile(int kind) => MatchTile(_nextId++, kind);

  /// Başlangıçta hazır eşleşme olmayan ve en az bir hamlesi olan tahta.
  void fill() {
    do {
      grid = List.generate(rows, (_) => List<MatchTile?>.filled(cols, null));
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          int k;
          do {
            k = rnd.nextInt(kinds);
          } while ((c >= 2 &&
                  grid[r][c - 1]!.kind == k &&
                  grid[r][c - 2]!.kind == k) ||
              (r >= 2 &&
                  grid[r - 1][c]!.kind == k &&
                  grid[r - 2][c]!.kind == k));
          grid[r][c] = _newTile(k);
        }
      }
    } while (findMoves().isEmpty);
  }

  void swap((int, int) a, (int, int) b) {
    final t = grid[a.$1][a.$2];
    grid[a.$1][a.$2] = grid[b.$1][b.$2];
    grid[b.$1][b.$2] = t;
  }

  /// 3 ya da daha uzun yatay/dikey dizilerdeki hücreler.
  Set<(int, int)> findMatches() {
    final out = <(int, int)>{};
    for (var r = 0; r < rows; r++) {
      var run = 1;
      for (var c = 1; c <= cols; c++) {
        final same =
            c < cols &&
            grid[r][c] != null &&
            grid[r][c - 1] != null &&
            grid[r][c]!.kind == grid[r][c - 1]!.kind;
        if (same) {
          run++;
        } else {
          if (run >= 3) {
            for (var k = c - run; k < c; k++) {
              out.add((r, k));
            }
          }
          run = 1;
        }
      }
    }
    for (var c = 0; c < cols; c++) {
      var run = 1;
      for (var r = 1; r <= rows; r++) {
        final same =
            r < rows &&
            grid[r][c] != null &&
            grid[r - 1][c] != null &&
            grid[r][c]!.kind == grid[r - 1][c]!.kind;
        if (same) {
          run++;
        } else {
          if (run >= 3) {
            for (var k = r - run; k < r; k++) {
              out.add((k, c));
            }
          }
          run = 1;
        }
      }
    }
    return out;
  }

  /// Eşleşme yaratan komşu takasları.
  List<((int, int), (int, int))> findMoves() {
    final moves = <((int, int), (int, int))>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        for (final (dr, dc) in const [(0, 1), (1, 0)]) {
          final r2 = r + dr;
          final c2 = c + dc;
          if (r2 >= rows || c2 >= cols) continue;
          swap((r, c), (r2, c2));
          if (findMatches().isNotEmpty) moves.add(((r, c), (r2, c2)));
          swap((r, c), (r2, c2));
        }
      }
    }
    return moves;
  }

  /// Eşleşenleri kaldırır, üsttekileri düşürür ve boşlukları yeni şekerlerle
  /// doldurur.
  void collapse(Set<(int, int)> removed) {
    for (final (r, c) in removed) {
      grid[r][c] = null;
    }
    for (var c = 0; c < cols; c++) {
      var write = rows - 1;
      for (var r = rows - 1; r >= 0; r--) {
        final t = grid[r][c];
        if (t != null) {
          grid[r][c] = null;
          grid[write][c] = t;
          write--;
        }
      }
      final missing = write + 1;
      for (var r = write; r >= 0; r--) {
        grid[r][c] = _newTile(rnd.nextInt(kinds))..fallFrom = missing;
      }
    }
  }

  /// Hamle kalmadıysa yeniden karıştır.
  void reshuffleIfStuck() {
    if (findMoves().isEmpty) fill();
  }
}

/// Üçle Patlat: aynı harfi yan yana üç tane getir, patlat! Her seviyede
/// belli bir harfi (ya da heceyi) toplamak gerekir; harf her patladığında
/// sesi okunur.
class LetterMatchGame extends ConsumerStatefulWidget {
  const LetterMatchGame({super.key, required this.islandId, this.level = 1});
  final String islandId;
  final int level;

  @override
  ConsumerState<LetterMatchGame> createState() => _LetterMatchGameState();
}

class _LetterMatchGameState extends ConsumerState<LetterMatchGame> {
  final _rnd = math.Random();
  final _fx = GameFx();
  final _boardKey = GlobalKey();
  late final AudioService _audio;
  late final AgeMode _mode;
  late final List<GameItem> _pool;

  late MatchBoard _board;
  late List<GameItem> _kinds;
  int _targetKind = 0;
  late final LevelTuning _tune;
  int _collected = 0;
  int _moves = 0;
  int _badSwaps = 0;
  int _restarts = 0;
  bool _busy = false;
  (int, int)? _selected;
  (int, int)? _dragStart;
  Set<(int, int)> _hint = {};
  Timer? _hintTimer;
  MascotMood _mood = MascotMood.idle;

  bool get _big => _mode == AgeMode.big;
  int get _rows => _big ? 7 : 6;
  int get _cols => _big ? 6 : 5;

  /// Tahtadaki şeker türü sayısı: ne kadar çok tür, o kadar zor.
  int get _kindCount => _big
      ? (_tune.from(0.7) ? 6 : (_tune.from(0.2) ? 5 : 4))
      : (_tune.from(0.7) ? 5 : (_tune.from(0.2) ? 4 : 3));
  int get _goal => _big ? _tune.lerpInt(10, 26) : _tune.lerpInt(8, 22);

  /// Usta modda hamle sınırı.
  int? get _moveLimit => _big
      ? (_goal * _tune.lerp(2.0, 1.25)).round()
      : (_tune.from(0.4) ? (_goal * _tune.lerp(2.8, 1.9)).round() : null);
  GameItem get _target => _kinds[_targetKind];

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _mode = ref.read(progressProvider).ageMode;
    _tune = LevelTuning(widget.level, _mode);
    _pool = GamePools.levelPool(
      CurriculumRepository.island(widget.islandId),
      _tune,
    );
    _audio.prefetch(_pool.map((i) => i.assetPath));
    _startLevel();
    Future.delayed(const Duration(milliseconds: 2600), _announce);
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _fx.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  /// Şekerin ortasına sığan kısa öğeler (harf, hece). Uzun kelimeler tahtayı
  /// karıştırır; yeterince kısa öğe yoksa hepsi kullanılır.
  List<GameItem> get _candyPool {
    final short = _pool
        .where((i) => stripMarks(i.arabic).runes.length <= 2)
        .toList();
    return short.length >= _kindCount ? short : _pool;
  }

  void _startLevel() {
    final pool = _candyPool;
    final shuffled = List.of(pool)..shuffle(_rnd);
    final n = math.min(_kindCount, shuffled.length);
    // Usta modda benzer öğeler (ikiz harf, aynı harfin başka harekesi) aynı
    // tahtada: dikkat ister.
    final first = shuffled.first;
    final similar = _big ? GamePools.similar(first, pool) : <GameItem>[];
    final chosen = <GameItem>[first, ...similar.take(1)];
    for (final i in shuffled) {
      if (chosen.length >= n) break;
      if (!chosen.contains(i)) chosen.add(i);
    }
    _kinds = chosen;
    _targetKind = _rnd.nextInt(_kinds.length);
    _board = MatchBoard(_rows, _cols, _kinds.length, _rnd);
    _collected = 0;
    _moves = 0;
    _selected = null;
    _resetHint();
  }

  void _announce() {
    if (!mounted) return;
    _target.play(_audio);
  }

  void _resetHint() {
    _hintTimer?.cancel();
    if (_hint.isNotEmpty) setState(() => _hint = {});
    // Minik kaşif uzun süre hamle yapmazsa bir hamle parlar.
    // İlk seviyenin başında nasıl oynanacağı hemen gösterilir.
    final firstMove = widget.level == 1 && _moves == 0;
    _hintTimer = Timer(Duration(seconds: firstMove ? 4 : (_big ? 12 : 7)), () {
      if (!mounted || _busy) return;
      final moves = _board.findMoves();
      if (moves.isEmpty) return;
      final m = moves[_rnd.nextInt(moves.length)];
      setState(() => _hint = {m.$1, m.$2});
    });
  }

  void _onTap(int r, int c) {
    if (_busy) return;
    final sel = _selected;
    if (sel == null) {
      _audio.playSfx(Sfx.tap);
      setState(() => _selected = (r, c));
      return;
    }
    if (sel == (r, c)) {
      setState(() => _selected = null);
      return;
    }
    final adjacent = (sel.$1 - r).abs() + (sel.$2 - c).abs() == 1;
    if (!adjacent) {
      setState(() => _selected = (r, c));
      return;
    }
    setState(() => _selected = null);
    _trySwap(sel, (r, c));
  }

  void _onDrag(int r, int c, Offset delta, double cell) {
    if (_busy || _dragStart != (r, c)) return;
    if (delta.distance < cell * 0.3) return;
    _dragStart = null;
    final horizontal = delta.dx.abs() > delta.dy.abs();
    final r2 = horizontal ? r : r + delta.dy.sign.toInt();
    final c2 = horizontal ? c + delta.dx.sign.toInt() : c;
    if (r2 < 0 || r2 >= _rows || c2 < 0 || c2 >= _cols) return;
    setState(() => _selected = null);
    _trySwap((r, c), (r2, c2));
  }

  Future<void> _trySwap((int, int) a, (int, int) b) async {
    _busy = true;
    _resetHint();
    setState(() => _board.swap(a, b));
    _audio.playSfx(Sfx.whoosh);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    var matches = _board.findMatches();
    if (matches.isEmpty) {
      // Eşleşme yok: geri dön.
      _badSwaps++;
      setState(() {
        _board.swap(a, b);
        _mood = MascotMood.oops;
      });
      _audio.playSfx(Sfx.wrong);
      await Future<void>.delayed(const Duration(milliseconds: 240));
      _busy = false;
      return;
    }
    _moves++;
    var combo = 0;
    while (matches.isNotEmpty && mounted) {
      combo++;
      final gotTarget = matches
          .where((p) => _board.at(p.$1, p.$2)!.kind == _targetKind)
          .length;
      setState(() {
        for (final (r, c) in matches) {
          _board.at(r, c)!.popping = true;
        }
        _collected = math.min(_goal, _collected + gotTarget);
        _mood = MascotMood.happy;
      });
      _audio.playSfx(Sfx.pop);
      final center = _globalCenterOf(matches);
      if (gotTarget > 0) {
        _target.play(_audio);
        _fx.celebrate(global: center, streak: combo);
      } else if (center != null) {
        _fx.burstAt(center, count: 10);
      }
      await Future<void>.delayed(const Duration(milliseconds: 230));
      if (!mounted) return;
      setState(() => _board.collapse(matches));
      // Bir kare sonra yeni şekerleri yerlerine düşür.
      await Future<void>.delayed(const Duration(milliseconds: 30));
      if (!mounted) return;
      setState(() {
        for (final row in _board.grid) {
          for (final t in row) {
            t?.fallFrom = 0;
          }
        }
      });
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      matches = _board.findMatches();
    }
    if (!mounted) return;
    ref.read(progressProvider.notifier).recordAnswer(correct: true);

    if (_collected >= _goal) {
      await _levelDone();
      return;
    }
    final limit = _moveLimit;
    if (limit != null && _moves >= limit) {
      // Hamle bitti: seviye yeniden.
      _restarts++;
      _audio.playSfx(Sfx.wrong);
      setState(() {
        _mood = MascotMood.oops;
        _startLevel();
      });
      _announce();
    } else if (_board.findMoves().isEmpty) {
      setState(_board.reshuffleIfStuck);
    }
    _busy = false;
  }

  Offset? _globalCenterOf(Set<(int, int)> cells) {
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || cells.isEmpty) return null;
    final cell = box.size.width / _cols;
    var x = 0.0;
    var y = 0.0;
    for (final (r, c) in cells) {
      x += (c + 0.5) * cell;
      y += (r + 0.5) * cell;
    }
    return box.localToGlobal(Offset(x / cells.length, y / cells.length));
  }

  Future<void> _levelDone() async {
    _audio.playSfx(Sfx.correct);
    _fx.celebrate(streak: 3);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    await finishGameLevel(
      context,
      ref,
      islandId: widget.islandId,
      gameId: GamePools.match,
      level: widget.level,
      stars: starsForRun(_badSwaps ~/ 2 + _restarts * 3, 10),
    );
  }

  @override
  Widget build(BuildContext context) {
    final limit = _moveLimit;
    return AdventureScaffold(
      title: 'Şeker Bahçesi',
      trailing: RoundBadge(text: 'Sv ${widget.level}'),
      bottom: MascotGuide(
        message: VoiceLines.matchIntro.text,
        audioKey: VoiceLines.matchIntro.key,
        mood: _mood,
        size: 76,
      ),
      body: GameFxLayer(
        fx: _fx,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Column(
            children: [
              _GoalBar(
                target: _target,
                kind: _targetKind,
                color: _CandyPainter.colors[_targetKind],
                collected: _collected,
                goal: _goal,
                movesLeft: limit == null ? null : limit - _moves,
                onListen: _announce,
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: _cols / _rows,
                    child: Container(
                      key: _boardKey,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF65A30D),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFF3F6212),
                          width: 4,
                        ),
                        boxShadow: softShadow(const Color(0x55000000)),
                      ),
                      child: LayoutBuilder(
                        builder: (context, box) =>
                            _buildBoard(box.maxWidth / _cols),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBoard(double cell) {
    final tiles = <Widget>[
      // Bahçe tarhı: açık-koyu yeşil yuvalar.
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(painter: _BedPainter(_rows, _cols)),
        ),
      ),
    ];
    for (var r = 0; r < _rows; r++) {
      for (var c = 0; c < _cols; c++) {
        final t = _board.at(r, c);
        if (t == null) continue;
        final selected = _selected == (r, c);
        final hinted = _hint.contains((r, c));
        Widget candy = _Candy(
          item: _kinds[t.kind],
          kind: t.kind,
          isTarget: !_big && t.kind == _targetKind,
          selected: selected,
        );
        if (hinted) {
          // İpucu: şeker hafifçe zıplar.
          final still = candy;
          candy = AmbientBuilder(
            builder: (_, time) => Transform.scale(
              scale: 1 + 0.08 * math.sin(time * 8).abs(),
              child: still,
            ),
          );
        }
        tiles.add(
          AnimatedPositioned(
            key: ValueKey(t.id),
            duration: Duration(milliseconds: t.fallFrom > 0 ? 0 : 260),
            curve: Curves.easeInCubic,
            left: c * cell,
            top: (r - t.fallFrom) * cell,
            width: cell,
            height: cell,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _onTap(r, c),
              onPanStart: (_) => _dragStart = (r, c),
              onPanUpdate: (d) => _onDrag(
                r,
                c,
                d.localPosition - Offset(cell / 2, cell / 2),
                cell,
              ),
              child: AnimatedScale(
                scale: t.popping
                    ? 0
                    : selected
                    ? 1.15
                    : 1,
                duration: Duration(milliseconds: t.popping ? 220 : 140),
                curve: t.popping ? Curves.easeInBack : Curves.easeOutBack,
                child: candy,
              ),
            ),
          ),
        );
      }
    }
    // Parmak ipucu: ilk şekerden ikinciye kayar.
    if (_hint.length == 2) {
      final pts = _hint.toList();
      final a = Offset((pts[0].$2 + 0.5) * cell, (pts[0].$1 + 0.5) * cell);
      final b = Offset((pts[1].$2 + 0.5) * cell, (pts[1].$1 + 0.5) * cell);
      tiles.add(
        IgnorePointer(
          child: AmbientBuilder(
            builder: (_, time) {
              final k = Curves.easeInOut.transform((time * 0.8) % 1);
              final p = Offset.lerp(a, b, k)!;
              return Stack(
                children: [
                  Positioned(
                    left: p.dx - 6,
                    top: p.dy - 2,
                    child: const Text('👆', style: TextStyle(fontSize: 40)),
                  ),
                ],
              );
            },
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(children: tiles),
    );
  }
}

class _GoalBar extends StatelessWidget {
  const _GoalBar({
    required this.target,
    required this.kind,
    required this.color,
    required this.collected,
    required this.goal,
    required this.movesLeft,
    required this.onListen,
  });

  final GameItem target;
  final int kind;
  final Color color;
  final int collected;
  final int goal;
  final int? movesLeft;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: AppColors.woodLight, width: 4),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: _Candy(item: target, kind: kind),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Topla: $collected / $goal',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.wood,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: collected / goal,
                    minHeight: 10,
                    color: color,
                    backgroundColor: const Color(0x22000000),
                  ),
                ),
                if (movesLeft != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Kalan hamle: $movesLeft',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: movesLeft! <= 3
                            ? AppColors.error
                            : AppColors.oceanDeep,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ListenButton(onTap: onListen, size: 52),
        ],
      ),
    );
  }
}

/// Şeker Bahçesi'nin şekerleri: her türün kendi şekli ve rengi var, harf
/// ortadaki krem renkli yuvarlakta büyük ve net durur.
class _Candy extends StatelessWidget {
  const _Candy({
    required this.item,
    required this.kind,
    this.isTarget = false,
    this.selected = false,
  });

  final GameItem item;
  final int kind;
  final bool isTarget;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _CandyPainter(kind, selected: selected, target: isTarget),
        child: Center(
          child: FractionallySizedBox(
            widthFactor: 0.58,
            heightFactor: 0.58,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ArabicText(
                item.arabic,
                fontSize: 34,
                height: 1.45,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1F2937),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CandyPainter extends CustomPainter {
  _CandyPainter(this.kind, {required this.selected, required this.target});

  final int kind;
  final bool selected;
  final bool target;

  static const colors = [
    Color(0xFFEF4444), // kırmızı lolipop
    Color(0xFFF59E0B), // turuncu yıldız
    Color(0xFF22C55E), // yeşil yonca
    Color(0xFF3B82F6), // mavi damla
    Color(0xFFA855F7), // mor sargılı şeker
    Color(0xFFEC4899), // pembe çiçek
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final r = s * 0.44;
    final color = colors[kind % colors.length];
    final dark = Color.lerp(color, Colors.black, 0.28)!;
    final light = Color.lerp(color, Colors.white, 0.5)!;

    if (selected) {
      canvas.drawCircle(
        c,
        r * 1.08,
        Paint()
          ..color = Colors.white
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    if (target) {
      canvas.drawCircle(
        c,
        r * 1.04,
        Paint()
          ..color = const Color(0xFFFDE047)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    final shape = switch (kind % 6) {
      0 => Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      1 => _star(c, r * 1.08, r * 0.62, 5),
      2 => _petals(c, r, 4, 0.58),
      3 => _drop(c, r),
      4 => _wrapped(c, r),
      _ => _petals(c, r, 6, 0.42),
    };
    // Gölge
    canvas.drawPath(
      shape.shift(Offset(0, s * 0.04)),
      Paint()..color = const Color(0x40000000),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          colors: [light, color, dark],
          stops: const [0, 0.6, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.1)),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.025,
    );
    // Lolipopun şeker sarmalı
    if (kind % 6 == 0) {
      final swirl = Paint()
        ..color = const Color(0x88FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.05;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.78),
        0.3,
        4.2,
        false,
        swirl,
      );
    }
    // Harfin oturduğu krem yuvarlak
    canvas.drawCircle(c, r * 0.6, Paint()..color = const Color(0xFFFFFBEB));
    canvas.drawCircle(
      c,
      r * 0.6,
      Paint()
        ..color = dark.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.018,
    );
    // Parlama
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-r * 0.55, -r * 0.62),
        width: r * 0.36,
        height: r * 0.2,
      ),
      Paint()..color = const Color(0xBBFFFFFF),
    );
  }

  Path _star(Offset c, double outer, double inner, int n) {
    final path = Path();
    for (var i = 0; i < n * 2; i++) {
      final a = -math.pi / 2 + i * math.pi / n;
      final rr = i.isEven ? outer : inner;
      final p = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  Path _petals(Offset c, double r, int n, double petal) {
    var path = Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.62));
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / n + (n == 4 ? math.pi / 4 : 0);
      final pc = c + Offset(math.cos(a), math.sin(a)) * r * (1 - petal);
      path = Path.combine(
        PathOperation.union,
        path,
        Path()..addOval(Rect.fromCircle(center: pc, radius: r * petal)),
      );
    }
    return path;
  }

  Path _drop(Offset c, double r) => Path()
    ..moveTo(c.dx, c.dy - r * 1.05)
    ..cubicTo(
      c.dx + r * 0.35,
      c.dy - r * 0.55,
      c.dx + r * 0.95,
      c.dy - r * 0.05,
      c.dx + r * 0.9,
      c.dy + r * 0.3,
    )
    ..arcToPoint(
      Offset(c.dx - r * 0.9, c.dy + r * 0.3),
      radius: Radius.circular(r * 0.92),
    )
    ..cubicTo(
      c.dx - r * 0.95,
      c.dy - r * 0.05,
      c.dx - r * 0.35,
      c.dy - r * 0.55,
      c.dx,
      c.dy - r * 1.05,
    )
    ..close();

  Path _wrapped(Offset c, double r) {
    var path = Path()
      ..addOval(Rect.fromCenter(center: c, width: r * 1.55, height: r * 1.45));
    for (final side in [-1.0, 1.0]) {
      final tip = c.dx + side * r * 1.08;
      path = Path.combine(
        PathOperation.union,
        path,
        Path()
          ..moveTo(c.dx + side * r * 0.6, c.dy)
          ..lineTo(tip, c.dy - r * 0.55)
          ..quadraticBezierTo(tip - side * r * 0.15, c.dy, tip, c.dy + r * 0.55)
          ..close(),
      );
    }
    return path;
  }

  @override
  bool shouldRepaint(_CandyPainter old) =>
      old.kind != kind || old.selected != selected || old.target != target;
}

/// Tahtanın zemini: dama desenli bahçe yuvaları.
class _BedPainter extends CustomPainter {
  const _BedPainter(this.rows, this.cols);
  final int rows;
  final int cols;

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / cols;
    final ch = size.height / rows;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(c * cw + 2, r * ch + 2, cw - 4, ch - 4),
            Radius.circular(cw * 0.22),
          ),
          Paint()
            ..color = (r + c).isEven
                ? const Color(0xFFD9F99D)
                : const Color(0xFFBEF264),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BedPainter old) => old.rows != rows || old.cols != cols;
}
