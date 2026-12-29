import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/arabic_text.dart';

enum TileState { normal, correct, wrong, faded }

/// Oyunlardaki büyük Arapça seçim taşı. Yanlışta sallanır, doğruda yeşerir.
class ArabicChoiceTile extends StatefulWidget {
  const ArabicChoiceTile({
    super.key,
    required this.text,
    required this.onTap,
    this.caption,
    this.state = TileState.normal,
    this.fontSize = 48,
    this.semanticLabel,
    this.color,
  });

  final String text;
  final String? caption;
  final VoidCallback? onTap;
  final TileState state;
  final double fontSize;
  final String? semanticLabel;

  /// Kutunun rengi; verilmezse metne göre canlı bir renk seçilir.
  final Color? color;

  @override
  State<ArabicChoiceTile> createState() => _ArabicChoiceTileState();
}

class _ArabicChoiceTileState extends State<ArabicChoiceTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void didUpdateWidget(ArabicChoiceTile old) {
    super.didUpdateWidget(old);
    if (widget.state == TileState.wrong && old.state != TileState.wrong) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? AppColors.vividFor(widget.text);
    final color = switch (widget.state) {
      TileState.correct => const Color(0xFF22C55E),
      TileState.wrong => const Color(0xFFEF4444),
      TileState.faded => const Color(0xFFB8C4D6),
      TileState.normal => base,
    };
    final border = AppColors.deep(color);
    return Semantics(
      button: true,
      label: widget.semanticLabel ?? widget.caption ?? widget.text,
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) => Transform.translate(
          offset: Offset(math.sin(_shake.value * math.pi * 6) * 10, 0),
          child: child,
        ),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: widget.state == TileState.correct ? 1.08 : 1,
            duration: const Duration(milliseconds: 200),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color.lerp(color, Colors.white, 0.25)!, color],
                ),
                borderRadius: AppRadii.cardRadius,
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: [
                  BoxShadow(color: border, offset: const Offset(0, 6)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ArabicText(
                      widget.text,
                      fontSize: widget.fontSize,
                      height: 1.7,
                      color: Colors.white,
                      shadows: const [
                        Shadow(color: Color(0x66000000), offset: Offset(0, 2)),
                      ],
                    ),
                  ),
                  if (widget.caption != null)
                    Text(
                      widget.caption!,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Üst çubukta "3 / 8" sayacı.
class RoundBadge extends StatelessWidget {
  const RoundBadge({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.woodLight,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.wood, width: 3),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.sand,
        fontWeight: FontWeight.w900,
        fontSize: 18,
      ),
    ),
  );
}

/// Can kalpleri.
class HeartsRow extends StatelessWidget {
  const HeartsRow({super.key, required this.lives, this.max = 3});
  final int lives;
  final int max;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$lives can',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < max; i++)
          AnimatedScale(
            scale: i < lives ? 1 : 0.7,
            duration: const Duration(milliseconds: 250),
            child: Icon(
              Icons.favorite_rounded,
              size: 30,
              color: i < lives
                  ? const Color(0xFFEF4444)
                  : const Color(0x55FFFFFF),
            ),
          ),
      ],
    ),
  );
}

/// Büyük "dinle" düğmesi.
class ListenButton extends StatelessWidget {
  const ListenButton({super.key, required this.onTap, this.size = 64});
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Tekrar dinle',
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.gold,
          border: Border.all(color: AppColors.wood, width: 4),
          boxShadow: const [
            BoxShadow(color: AppColors.wood, offset: Offset(0, 4)),
          ],
        ),
        child: Icon(
          Icons.volume_up_rounded,
          color: Colors.white,
          size: size * 0.55,
        ),
      ),
    ),
  );
}

/// Seri (combo) rozeti: art arda doğru cevaplarda parlar.
class StreakBadge extends StatelessWidget {
  const StreakBadge({super.key, required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 250),
    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
    child: streak >= 2
        ? Container(
            key: ValueKey(streak),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Text(
              '🔥 $streak seri!',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          )
        : const SizedBox(key: ValueKey(0), height: 34),
  );
}

/// Oyunlar 3 seviyelidir.
const int kGameLevels = 3;

/// Seviye geçişinde ekranda kısa süre beliren "Seviye 2!" kutlaması.
Future<void> showLevelUp(BuildContext context, int level) async {
  final nav = Navigator.of(context);
  var closed = false;
  final dialog = showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Seviye',
    barrierColor: const Color(0x66000000),
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (_, _, _) => Center(child: _LevelUpCard(level: level)),
    transitionBuilder: (_, a, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
      child: child,
    ),
  ).whenComplete(() => closed = true);
  await Future<void>.delayed(const Duration(milliseconds: 1600));
  if (!closed && nav.mounted) nav.pop();
  await dialog;
}

class _LevelUpCard extends StatelessWidget {
  const _LevelUpCard({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 22),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.gold, width: 6),
        boxShadow: softShadow(const Color(0x66000000)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🚀', style: TextStyle(fontSize: 54)),
          Text(
            'Seviye $level!',
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: AppColors.wood,
            ),
          ),
          Text(
            level == kGameLevels
                ? 'Son seviye, biraz daha zor!'
                : 'Daha hızlı, daha zor!',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.oceanDeep,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Üst çubuk için "Sv 2 · 3/5" rozeti.
class LevelBadge extends StatelessWidget {
  const LevelBadge({
    super.key,
    required this.level,
    required this.progress,
    required this.goal,
  });

  /// 1'den başlar.
  final int level;
  final int progress;
  final int goal;

  @override
  Widget build(BuildContext context) =>
      RoundBadge(text: 'Sv $level · $progress/$goal');
}

/// Toplam hata ve soru sayısına göre yıldız.
int starsForRun(int mistakes, int total) {
  final ratio = total == 0 ? 0 : mistakes / total;
  if (ratio <= 0.1) return 3;
  if (ratio <= 0.3) return 2;
  return 1;
}

/// Tur tabanlı oyunlarda seviye planı: her seviyenin tur sayısı.
class LevelPlan {
  const LevelPlan(this.sizes);
  final List<int> sizes;

  int get total => sizes.fold(0, (a, b) => a + b);

  /// 0'dan başlayan seviye.
  int levelOf(int round) {
    var acc = 0;
    for (var l = 0; l < sizes.length; l++) {
      acc += sizes[l];
      if (round < acc) return l;
    }
    return sizes.length - 1;
  }

  int startOf(int level) => sizes.take(level).fold(0, (a, b) => a + b);

  /// Bu tur yeni bir seviyenin ilk turu mu?
  bool startsLevel(int round) =>
      round > 0 && round < total && startOf(levelOf(round)) == round;
}
