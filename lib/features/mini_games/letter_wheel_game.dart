import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/game_levels.dart';
import '../../data/game_pools.dart';
import '../../data/voice_lines.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/game_fx.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../../shared/widgets/wooden_button.dart';
import 'grand_quiz_game.dart';
import 'mini_games_hub_screen.dart';
import 'widgets/game_widgets.dart';

/// Çarkın bir dilimi: ya bir soru türü ya da bir sürpriz.
class WheelSlice {
  const WheelSlice(
    this.label,
    this.emoji,
    this.color, {
    this.kinds,
    this.points = 10,
    this.bonus,
  });

  final String label;
  final String emoji;
  final Color color;

  /// Sorulacak soru türleri (sürprizde yok).
  final List<QuizKind>? kinds;
  final int points;
  final WheelBonus? bonus;
}

enum WheelBonus { gift, double, spinAgain }

const wheelSlices = [
  WheelSlice(
    'Dinle Bul',
    '👂',
    Color(0xFFEF4444),
    kinds: [QuizKind.hearLetter],
  ),
  WheelSlice(
    'Hediye',
    '🎁',
    Color(0xFFF59E0B),
    points: 20,
    bonus: WheelBonus.gift,
  ),
  WheelSlice('Hece', '🔤', Color(0xFF22C55E), kinds: [QuizKind.hearSyllable]),
  WheelSlice(
    'Şedde · Cezm',
    '🔗',
    Color(0xFF3B82F6),
    points: 15,
    kinds: [QuizKind.sedde, QuizKind.cezm],
  ),
  WheelSlice(
    'Çift Puan',
    '✖️2',
    Color(0xFFA855F7),
    points: 0,
    bonus: WheelBonus.double,
  ),
  WheelSlice(
    'Tenvin',
    '✨',
    Color(0xFFEC4899),
    points: 15,
    kinds: [QuizKind.tenvin],
  ),
  WheelSlice(
    'Kelime',
    '📖',
    Color(0xFF14B8A6),
    points: 15,
    kinds: [QuizKind.hearWord],
  ),
  WheelSlice(
    'Tekrar Çevir',
    '🔄',
    Color(0xFFF97316),
    points: 0,
    bonus: WheelBonus.spinAgain,
  ),
  WheelSlice(
    'Uzat',
    '〰️',
    Color(0xFF6366F1),
    points: 15,
    kinds: [QuizKind.med],
  ),
  WheelSlice(
    'Harfin Adı',
    '🏷️',
    Color(0xFF84CC16),
    kinds: [QuizKind.nameLetter],
  ),
];

/// Şans Çarkı: çarkı çevir, gelen dilimin sorusunu bil, puan topla.
/// Hediye ve çift puan dilimleri sürpriz yapar.
class LetterWheelGame extends ConsumerStatefulWidget {
  const LetterWheelGame({super.key, required this.islandId, this.level = 1});
  final String islandId;
  final int level;

  @override
  ConsumerState<LetterWheelGame> createState() => _LetterWheelGameState();
}

class _LetterWheelGameState extends ConsumerState<LetterWheelGame>
    with SingleTickerProviderStateMixin {
  final _rnd = math.Random();
  final _fx = GameFx();
  late final AudioService _audio;
  late final AgeMode _mode;
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  double _from = 0;
  double _to = 0;
  int _lastTickSlice = -1;

  int _spins = 0;
  int _score = 0;
  int _questions = 0;
  int _mistakes = 0;
  bool _double = false;
  bool _spinning = false;
  WheelSlice? _landed;
  QuizQuestion? _q;
  int? _chosen;
  MascotMood _mood = MascotMood.idle;

  bool get _big => _mode == AgeMode.big;
  late final LevelTuning _tune;
  int get _totalSpins => _big ? _tune.lerpInt(8, 15) : _tune.lerpInt(6, 12);

  double get _angle =>
      _from + (_to - _from) * Curves.easeOutCubic.transform(_spin.value);

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    _mode = ref.read(progressProvider).ageMode;
    _tune = LevelTuning.of(widget.islandId, widget.level, _mode);
    _spin.addListener(_onSpinTick);
  }

  @override
  void dispose() {
    _spin.dispose();
    _fx.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  /// Çark dönerken her dilim geçişinde tık sesi.
  void _onSpinTick() {
    final slice = _sliceAt(_angle);
    if (slice != _lastTickSlice) {
      _lastTickSlice = slice;
      _audio.playSfx(Sfx.tap);
    }
  }

  /// İbre tepede; çark [angle] kadar döndüğünde ibrenin gösterdiği dilim.
  int _sliceAt(double angle) {
    final n = wheelSlices.length;
    final seg = 2 * math.pi / n;
    final a = ((-angle) % (2 * math.pi) + 2 * math.pi) % (2 * math.pi);
    return (a / seg).floor() % n;
  }

  Future<void> _doSpin() async {
    if (_spinning || _q != null || _spins >= _totalSpins) return;
    setState(() {
      _spinning = true;
      _landed = null;
    });
    _audio.playSfx(Sfx.whoosh);
    final n = wheelSlices.length;
    final seg = 2 * math.pi / n;
    final target = _rnd.nextInt(n);
    _from = _angle % (2 * math.pi);
    // Dilimin ortasına (biraz oynayarak) düşecek açı.
    final wobble = (_rnd.nextDouble() - 0.5) * seg * 0.6;
    final want = -(target * seg + seg / 2 + wobble);
    var to = want;
    while (to > _from - 4 * math.pi) {
      to -= 2 * math.pi;
    }
    _to = to;
    await _spin.forward(from: 0);
    if (!mounted) return;
    _spins++;
    final slice = wheelSlices[_sliceAt(_angle)];
    setState(() {
      _spinning = false;
      _landed = slice;
    });
    await _resolve(slice);
  }

  Future<void> _resolve(WheelSlice slice) async {
    switch (slice.bonus) {
      case WheelBonus.gift:
        _audio.playSfx(Sfx.star);
        _fx.celebrate(streak: 3);
        setState(() {
          _score += _double ? slice.points * 2 : slice.points;
          _double = false;
          _mood = MascotMood.happy;
        });
        await _maybeFinish();
      case WheelBonus.double:
        _audio.playSfx(Sfx.unlock);
        setState(() => _double = true);
        await _maybeFinish();
      case WheelBonus.spinAgain:
        _audio.playSfx(Sfx.whoosh);
        // Bedava tur: sayılmaz.
        setState(() => _spins--);
      case null:
        final q = buildQuiz(
          _rnd,
          count: 1,
          optionCount: _big || _tune.from(0.4) ? 4 : 3,
          // İleri seviyelerde çeldiriciler cevaba benzer.
          hard: _big || _tune.from(0.6),
          only: slice.kinds,
        ).first;
        setState(() {
          _q = q;
          _chosen = null;
          _questions++;
        });
        _ask();
    }
  }

  Future<void> _ask() async {
    final q = _q;
    if (q == null) return;
    await _audio.speakGuide(q.prompt.text, key: q.prompt.key);
    if (!mounted || _q != q) return;
    if (q.sound != null) await q.sound!.play(_audio);
  }

  void _replay() {
    final q = _q;
    if (q == null || _chosen != null) return;
    if (q.sound != null) {
      q.sound!.play(_audio);
    } else {
      _audio.speakGuide(q.prompt.text, key: q.prompt.key);
    }
  }

  Future<void> _answer(int i) async {
    final q = _q;
    if (q == null || _chosen != null) return;
    final ok = i == q.correct;
    final slice = _landed!;
    final notifier = ref.read(progressProvider.notifier);
    notifier.recordAnswer(correct: ok, unitId: ok ? null : q.answer.id);
    setState(() {
      _chosen = i;
      if (ok) {
        _score += _double ? slice.points * 2 : slice.points;
        _mood = MascotMood.happy;
      } else {
        _mistakes++;
        _mood = MascotMood.oops;
      }
      _double = false;
    });
    _audio.playSfx(ok ? Sfx.correct : Sfx.wrong);
    if (ok) {
      _fx.celebrate();
    } else {
      q.answer.play(_audio);
    }
    await Future<void>.delayed(Duration(milliseconds: ok ? 1100 : 1800));
    if (!mounted) return;
    setState(() {
      _q = null;
      _chosen = null;
      _mood = MascotMood.idle;
    });
    await _maybeFinish();
  }

  Future<void> _maybeFinish() async {
    if (_spins < _totalSpins) return;
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    await finishGameLevel(
      context,
      ref,
      islandId: widget.islandId,
      gameId: GamePools.wheel,
      level: widget.level,
      stars: starsForRun(_mistakes, math.max(1, _questions)),
    );
  }

  TileState _stateOf(int i) {
    final q = _q!;
    if (_chosen == null) return TileState.normal;
    if (i == q.correct) return TileState.correct;
    if (i == _chosen) return TileState.wrong;
    return TileState.faded;
  }

  @override
  Widget build(BuildContext context) {
    final q = _q;
    return AdventureScaffold(
      fx: _fx,
      title: 'Şans Çarkı',
      trailing: RoundBadge(text: 'Sv ${widget.level} · ⭐ $_score'),
      bottom: MascotGuide(
        message: VoiceLines.wheelIntro.text,
        audioKey: VoiceLines.wheelIntro.key,
        mood: _mood,
        size: 72,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            Row(
              children: [
                RoundBadge(
                  text:
                      'Tur ${math.min(_spins + 1, _totalSpins)} / $_totalSpins',
                ),
                const Spacer(),
                if (_double) const RoundBadge(text: '✖️2 Çift puan!'),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(child: q == null ? _buildWheel() : _buildQuestion(q)),
          ],
        ),
      ),
    );
  }

  Widget _buildWheel() {
    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _doSpin,
            onVerticalDragEnd: (_) => _doSpin(),
            onHorizontalDragEnd: (_) => _doSpin(),
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _spin,
                      builder: (_, child) =>
                          Transform.rotate(angle: _angle, child: child),
                      child: const RepaintBoundary(child: _WheelFace()),
                    ),
                    // Ortadaki göbek
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.gold,
                        border: Border.all(color: AppColors.wood, width: 5),
                      ),
                      alignment: Alignment.center,
                      child: const Text('🎡', style: TextStyle(fontSize: 30)),
                    ),
                    // İbre
                    const Align(
                      alignment: Alignment.topCenter,
                      child: CustomPaint(
                        size: Size(40, 46),
                        painter: _PointerPainter(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (_landed != null && !_spinning)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '${_landed!.emoji}  ${_landed!.label}${_landed!.bonus == WheelBonus.gift ? ' +${_landed!.points}' : ''}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                shadows: [Shadow(color: Color(0x88000000), blurRadius: 4)],
              ),
            ),
          ),
        WoodenButton(
          label: _spinning ? 'Dönüyor...' : 'Çevir!',
          icon: Icons.refresh_rounded,
          color: AppColors.success,
          darkColor: const Color(0xFF15803D),
          onPressed: _spinning ? null : _doSpin,
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildQuestion(QuizQuestion q) {
    final slice = _landed!;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: slice.color,
            borderRadius: AppRadii.cardRadius,
            border: Border.all(color: Colors.white, width: 4),
          ),
          child: Row(
            children: [
              Text(slice.emoji, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  q.prompt.text,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              ListenButton(onTap: _replay, size: 52),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.25,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var i = 0; i < q.options.length; i++)
                  ArabicChoiceTile(
                    key: ValueKey('w${_questions}_$i'),
                    color:
                        AppColors.vivid[(i * 3 + 1) % AppColors.vivid.length],
                    text: q.options[i].arabic,
                    semanticLabel: q.options[i].label,
                    fontSize: q.options[i].kind == GameItemKind.letter
                        ? 60
                        : 44,
                    state: _stateOf(i),
                    onTap: _chosen == null ? () => _answer(i) : null,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WheelFace extends StatelessWidget {
  const _WheelFace();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _WheelPainter(), child: SizedBox.expand());
}

class _WheelPainter extends CustomPainter {
  _WheelPainter();

  final String? font = GoogleFonts.nunito().fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 6;
    final n = wheelSlices.length;
    final seg = 2 * math.pi / n;
    // Dış çember
    canvas.drawCircle(c, r + 6, Paint()..color = AppColors.wood);
    for (var i = 0; i < n; i++) {
      final s = wheelSlices[i];
      // Dilim i, tepeden (−π/2) saat yönünde başlar.
      final start = -math.pi / 2 + i * seg;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        start,
        seg,
        true,
        Paint()..color = s.color,
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        start,
        seg,
        true,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      // Simge ve yazı dilimin ortasında, merkeze doğru okunur.
      final mid = start + seg / 2;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(mid + math.pi / 2);
      final emoji = TextPainter(
        text: TextSpan(
          text: s.emoji,
          style: TextStyle(fontSize: r * 0.15),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      emoji.paint(canvas, Offset(-emoji.width / 2, -r * 0.9));
      // Yazı yarıçap boyunca, dıştan merkeze doğru okunur.
      canvas.save();
      canvas.translate(0, -r * 0.47);
      canvas.rotate(-math.pi / 2);
      // Sol yarıdaki yazılar ters durmasın.
      if (math.cos(mid) < 0) canvas.rotate(math.pi);
      final label = TextPainter(
        text: TextSpan(
          text: s.label,
          style: TextStyle(
            fontFamily: font,
            fontSize: r * 0.085,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            shadows: const [Shadow(color: Color(0x99000000), blurRadius: 3)],
          ),
        ),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();
      final room = r * 0.5;
      final k = math.min(1.0, room / label.width);
      canvas.scale(k);
      label.paint(canvas, Offset(-label.width / 2, -label.height / 2));
      canvas.restore();
      canvas.restore();
    }
    // Çevredeki ışıklar
    for (var i = 0; i < n * 2; i++) {
      final a = i * seg / 2;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * (r + 3),
        3.5,
        Paint()..color = i.isEven ? const Color(0xFFFDE047) : Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(_WheelPainter old) => false;
}

class _PointerPainter extends CustomPainter {
  const _PointerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.1, 0)
      ..lineTo(size.width * 0.9, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(
      path.shift(const Offset(0, 3)),
      Paint()..color = const Color(0x55000000),
    );
    canvas.drawPath(path, Paint()..color = const Color(0xFFDC2626));
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_PointerPainter old) => false;
}
