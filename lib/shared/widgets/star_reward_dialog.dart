import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/asset_registry.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import 'confetti_overlay.dart';
import 'mascot_guide_widget.dart';
import 'name_entry.dart';
import 'wooden_button.dart';

/// Yıldız kazanma kutlaması. Tamamlanınca kapanır.
Future<void> showStarReward(
  BuildContext context, {
  required int stars,
  String title = 'Harika!',
  String? subtitle,
  bool bridgeUnlocked = false,
  String buttonLabel = 'Devam',
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0xAA0E7490),
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => StarRewardDialog(
      stars: stars,
      title: title,
      subtitle: subtitle,
      bridgeUnlocked: bridgeUnlocked,
      buttonLabel: buttonLabel,
    ),
    transitionBuilder: (_, anim, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
      child: child,
    ),
  );
}

class StarRewardDialog extends ConsumerStatefulWidget {
  const StarRewardDialog({
    super.key,
    required this.stars,
    required this.title,
    this.subtitle,
    this.bridgeUnlocked = false,
    this.buttonLabel = 'Devam',
  });

  final int stars;
  final String title;
  final String? subtitle;
  final bool bridgeUnlocked;
  final String buttonLabel;

  @override
  ConsumerState<StarRewardDialog> createState() => _StarRewardDialogState();
}

class _StarRewardDialogState extends ConsumerState<StarRewardDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  static const _confettiLottie = 'assets/animations/confetti.json';

  @override
  void initState() {
    super.initState();
    final audio = ref.read(audioServiceProvider);
    _c.addListener(() {
      // Her yıldız belirdiğinde bir "parıltı" sesi.
      for (var i = 0; i < widget.stars; i++) {
        final start = 0.2 + i * 0.22;
        if (_c.value >= start && _played <= i) {
          _played = i + 1;
          audio.playSfx(Sfx.star);
        }
      }
    });
    _c.forward();
    if (widget.bridgeUnlocked) audio.playSfx(Sfx.unlock);
  }

  int _played = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final confetti = AssetRegistry.has(_confettiLottie)
        ? Lottie.asset(
            _confettiLottie,
            repeat: false,
            errorBuilder: (_, _, _) => const ConfettiOverlay(),
          )
        : const ConfettiOverlay();

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: confetti),
          Padding(
            padding: const EdgeInsets.all(28),
            child: WoodenCard(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: CustomPaint(
                      painter: OwlPainter(mood: MascotMood.happy, flap: 0.6),
                    ),
                  ),
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: AppColors.wood),
                  ),
                  const SizedBox(height: 4),
                  const PersonalPraise(),
                  const SizedBox(height: 12),
                  AnimatedBuilder(
                    animation: _c,
                    builder: (_, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < 3; i++)
                          _AnimatedStar(
                            t: ((_c.value - (0.2 + i * 0.22)) / 0.3).clamp(
                              0.0,
                              1.0,
                            ),
                            filled: i < widget.stars,
                            big: i == 1,
                          ),
                      ],
                    ),
                  ),
                  if (widget.bridgeUnlocked) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Text(
                        '🌉 Yeni köprü açıldı!',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ),
                  ],
                  if (widget.subtitle != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      widget.subtitle!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  WoodenButton.green(
                    label: widget.buttonLabel,
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedStar extends StatelessWidget {
  const _AnimatedStar({
    required this.t,
    required this.filled,
    required this.big,
  });
  final double t;
  final bool filled;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final scale = filled ? Curves.elasticOut.transform(t) : 1.0;
    final size = big ? 72.0 : 56.0;
    return Padding(
      padding: EdgeInsets.only(left: 6, right: 6, bottom: big ? 18 : 0),
      child: Transform.scale(
        scale: filled ? scale : 1,
        child: Transform.rotate(
          angle: (1 - t) * 1.2,
          child: StarIcon(filled: filled && t > 0, size: size),
        ),
      ),
    );
  }
}
