import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';

/// Ahşap görünümlü, basınca içeri gömülen büyük çocuk butonu.
class WoodenButton extends ConsumerStatefulWidget {
  const WoodenButton({
    super.key,
    this.label,
    this.icon,
    this.onPressed,
    this.color = AppColors.woodLight,
    this.darkColor = AppColors.wood,
    this.foreground = AppColors.sand,
    this.fontSize = 22,
    this.padding = const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
    this.expand = false,
    this.semanticLabel,
  }) : assert(label != null || icon != null);

  /// Yeşil "doğru/devam" butonu.
  const WoodenButton.green({
    super.key,
    this.label,
    this.icon,
    this.onPressed,
    this.fontSize = 22,
    this.padding = const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
    this.expand = false,
    this.semanticLabel,
  }) : color = AppColors.success,
       darkColor = const Color(0xFF047857),
       foreground = AppColors.white;

  final String? label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color color;
  final Color darkColor;
  final Color foreground;
  final double fontSize;
  final EdgeInsets padding;
  final bool expand;
  final String? semanticLabel;

  @override
  ConsumerState<WoodenButton> createState() => _WoodenButtonState();
}

class _WoodenButtonState extends ConsumerState<WoodenButton> {
  bool _down = false;

  bool get _enabled => widget.onPressed != null;

  void _set(bool v) {
    if (_enabled && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    const depth = 6.0;
    final color = _enabled ? widget.color : AppColors.fog;
    final dark = _enabled ? widget.darkColor : const Color(0xFF94A3B8);

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null)
          Icon(
            widget.icon,
            color: widget.foreground,
            size: widget.fontSize + 6,
          ),
        if (widget.icon != null && widget.label != null)
          const SizedBox(width: 10),
        if (widget.label != null)
          Flexible(
            child: Text(
              widget.label!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily,
                color: widget.foreground,
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w900,
                shadows: const [
                  Shadow(color: Color(0x66000000), offset: Offset(0, 2)),
                ],
              ),
            ),
          ),
      ],
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel ?? widget.label,
      child: GestureDetector(
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: _enabled
            ? () {
                ref.read(audioServiceProvider).playSfx(Sfx.tap);
                widget.onPressed!();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          margin: EdgeInsets.only(
            top: _down ? depth : 0,
            bottom: _down ? 0 : depth,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadii.cardRadius,
            color: dark,
            boxShadow: [
              BoxShadow(color: dark, offset: Offset(0, _down ? 0 : depth)),
              if (!_down)
                const BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 12,
                  offset: Offset(0, 10),
                ),
            ],
          ),
          child: Container(
            padding: widget.padding,
            decoration: BoxDecoration(
              borderRadius: AppRadii.cardRadius,
              border: Border.all(color: dark, width: 3),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color.lerp(color, Colors.white, 0.18)!, color],
              ),
            ),
            child: CustomPaint(
              painter: _WoodGrainPainter(dark.withValues(alpha: 0.18)),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Hafif ahşap damarları.
class _WoodGrainPainter extends CustomPainter {
  _WoodGrainPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i <= 3; i++) {
      final y = size.height * i / 4;
      final path = Path()..moveTo(0, y);
      path.quadraticBezierTo(size.width * 0.3, y - 4, size.width * 0.55, y + 2);
      path.quadraticBezierTo(size.width * 0.8, y + 5, size.width, y - 1);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_WoodGrainPainter old) => old.color != color;
}

/// Ahşap çerçeveli kart.
class WoodenCard extends StatelessWidget {
  const WoodenCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = AppColors.sand,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: AppColors.woodLight, width: 6),
        boxShadow: softShadow(AppColors.wood.withValues(alpha: 0.6)),
      ),
      padding: padding,
      child: child,
    );
  }
}
