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
  });

  final String text;
  final String? caption;
  final VoidCallback? onTap;
  final TileState state;
  final double fontSize;
  final String? semanticLabel;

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
    final (fill, border) = switch (widget.state) {
      TileState.correct => (const Color(0xFFD1FAE5), AppColors.success),
      TileState.wrong => (const Color(0xFFFEE2E2), AppColors.error),
      TileState.faded => (
        AppColors.sand.withValues(alpha: 0.6),
        AppColors.woodLight,
      ),
      TileState.normal => (AppColors.sand, AppColors.woodLight),
    };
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
                color: fill,
                borderRadius: AppRadii.cardRadius,
                border: Border.all(color: border, width: 5),
                boxShadow: [
                  BoxShadow(color: border, offset: const Offset(0, 5)),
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
                    ),
                  ),
                  if (widget.caption != null)
                    Text(
                      widget.caption!,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppColors.wood,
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
