import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/lesson_unit_model.dart';
import '../../../shared/widgets/arabic_text.dart';
import '../../../shared/widgets/wooden_button.dart';

/// Nokta yerleştirmenin saf doğrulama kuralı: yalnızca harfin kendi
/// bölgesinde, tam nokta sayısı kadar nokta olmalı.
bool isDotPlacementCorrect(LetterModel target, Map<DotZone, int> placed) {
  for (final zone in [DotZone.above, DotZone.inside, DotZone.below]) {
    final expected = zone == target.dotZone ? target.dotCount : 0;
    if ((placed[zone] ?? 0) != expected) return false;
  }
  return true;
}

/// Noktasız harf gövdesine doğru sayıda noktayı doğru bölgeye (üst / iç /
/// alt) sürükle-bırak ile yerleştirme tahtası.
///
/// Hem ders adım 3'te hem de "Nokta Avı" mini oyununda kullanılır.
class DotPlacementBoard extends ConsumerStatefulWidget {
  const DotPlacementBoard({
    super.key,
    required this.target,
    required this.onChecked,
    this.showReference = false,
  });

  final LetterModel target;

  /// Kontrol sonucu. Doğruysa tahta kilitlenir.
  final ValueChanged<bool> onChecked;

  /// Hedef harfi köşede küçük bir ipucu olarak göster.
  final bool showReference;

  @override
  ConsumerState<DotPlacementBoard> createState() => _DotPlacementBoardState();
}

class _DotPlacementBoardState extends ConsumerState<DotPlacementBoard>
    with SingleTickerProviderStateMixin {
  final Map<DotZone, int> _placed = {
    DotZone.above: 0,
    DotZone.inside: 0,
    DotZone.below: 0,
  };
  bool _solved = false;

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void didUpdateWidget(DotPlacementBoard old) {
    super.didUpdateWidget(old);
    if (old.target.id != widget.target.id) {
      _placed.updateAll((_, _) => 0);
      _solved = false;
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  int get _total => _placed.values.fold(0, (a, b) => a + b);

  void _add(DotZone zone) {
    if (_solved || _total >= 4) return;
    ref.read(audioServiceProvider).playSfx(Sfx.pop);
    setState(() => _placed[zone] = _placed[zone]! + 1);
  }

  void _remove(DotZone zone) {
    if (_solved || _placed[zone] == 0) return;
    setState(() => _placed[zone] = _placed[zone]! - 1);
  }

  void _check() {
    final ok = isDotPlacementCorrect(widget.target, _placed);
    if (ok) {
      setState(() => _solved = true);
    } else {
      _shake.forward(from: 0);
      setState(() => _placed.updateAll((_, _) => 0));
    }
    widget.onChecked(ok);
  }

  @override
  Widget build(BuildContext context) {
    final body = widget.target.dotlessBody ?? widget.target.arabic;
    return Column(
      children: [
        Expanded(
          child: AnimatedBuilder(
            animation: _shake,
            builder: (_, child) => Transform.translate(
              offset: Offset(math.sin(_shake.value * math.pi * 6) * 12, 0),
              child: child,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppRadii.cardRadius,
                border: Border.all(
                  color: _solved ? AppColors.success : const Color(0xFF8338EC),
                  width: 6,
                ),
                boxShadow: softShadow(const Color(0x44000000)),
              ),
              child: ClipRRect(
                borderRadius: AppRadii.cardRadius,
                child: Stack(
                  children: [
                    // Harf gövdesi (çözülünce gerçek harf)
                    Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        transitionBuilder: (c, a) =>
                            ScaleTransition(scale: a, child: c),
                        child: ArabicText(
                          _solved ? widget.target.arabic : body,
                          key: ValueKey(_solved),
                          fontSize: 120,
                          height: 1.6,
                          color: _solved ? AppColors.success : AppColors.ink,
                        ),
                      ),
                    ),
                    // Bölgeler
                    Column(
                      children: [
                        for (final zone in [
                          DotZone.above,
                          DotZone.inside,
                          DotZone.below,
                        ])
                          Expanded(
                            child: _Zone(
                              zone: zone,
                              count: _placed[zone]!,
                              solved: _solved,
                              onAccept: () => _add(zone),
                              onTapDot: () => _remove(zone),
                            ),
                          ),
                      ],
                    ),
                    if (widget.showReference && !_solved)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: AppColors.sand,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.gold, width: 2),
                          ),
                          child: ArabicText(
                            widget.target.arabic,
                            fontSize: 30,
                            height: 1.5,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Nokta kaynağı
            Draggable<String>(
              data: 'dot',
              feedback: const _Dot(size: 34, lifted: true),
              childWhenDragging: const _DotSource(dim: true),
              child: const _DotSource(),
            ),
            const SizedBox(width: 16),
            WoodenButton.green(
              label: 'Kontrol Et',
              icon: Icons.check_rounded,
              onPressed: _solved ? null : _check,
            ),
          ],
        ),
      ],
    );
  }
}

class _Zone extends StatelessWidget {
  const _Zone({
    required this.zone,
    required this.count,
    required this.solved,
    required this.onAccept,
    required this.onTapDot,
  });

  final DotZone zone;
  final int count;
  final bool solved;
  final VoidCallback onAccept;
  final VoidCallback onTapDot;

  @override
  Widget build(BuildContext context) {
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => !solved,
      onAcceptWithDetails: (_) => onAccept(),
      builder: (context, candidate, _) {
        final hovering = candidate.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            // Her bölge kendi canlı rengiyle: üst mavi, iç sarı, alt pembe.
            color: hovering
                ? AppColors.goldLight.withValues(alpha: 0.55)
                : zone.tint,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: hovering ? AppColors.gold : zone.tint.withAlpha(255),
              width: hovering ? 4 : 2,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: 8,
                top: 4,
                child: Text(
                  zone.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.deep(zone.tint.withAlpha(255)),
                  ),
                ),
              ),
              if (!solved)
                Align(
                  // "İçinde" noktası harfin karnına (ör. Cim'in çanağına)
                  // düşer; bölgenin ortası harfin üst çizgisine denk gelir.
                  alignment: zone == DotZone.inside
                      ? const Alignment(0, 0.85)
                      : Alignment.center,
                  child: Wrap(
                    spacing: 6,
                    children: [
                      for (var i = 0; i < count; i++)
                        GestureDetector(
                          onTap: onTapDot,
                          child: const _Dot(size: 26),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({this.size = 26, this.lifted = false});
  final double size;
  final bool lifted;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        center: Alignment(-0.3, -0.3),
        colors: [Color(0xFF6B4423), AppColors.ink],
      ),
      boxShadow: lifted
          ? const [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 10,
                offset: Offset(0, 6),
              ),
            ]
          : null,
    ),
  );
}

class _DotSource extends StatelessWidget {
  const _DotSource({this.dim = false});
  final bool dim;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: dim ? 0.6 : 1,
    child: Container(
      width: 84,
      height: 64,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFE066), Color(0xFFFF9F1C)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: const Stack(
        alignment: Alignment.center,
        children: [
          Positioned(left: 14, top: 12, child: _Dot(size: 18)),
          Positioned(right: 16, top: 16, child: _Dot(size: 18)),
          Positioned(bottom: 10, child: _Dot(size: 22)),
        ],
      ),
    ),
  );
}

/// Noktasız harfler için: harfi kendi gölgesine sürükleme görevi.
class ShadowMatchBoard extends ConsumerStatefulWidget {
  const ShadowMatchBoard({
    super.key,
    required this.target,
    required this.distractor,
    required this.onChecked,
  });

  final LetterModel target;
  final LetterModel distractor;
  final ValueChanged<bool> onChecked;

  @override
  ConsumerState<ShadowMatchBoard> createState() => _ShadowMatchBoardState();
}

class _ShadowMatchBoardState extends ConsumerState<ShadowMatchBoard> {
  bool _solved = false;
  late final bool _targetFirst = math.Random().nextBool();

  @override
  Widget build(BuildContext context) {
    final shadows = _targetFirst
        ? [widget.target, widget.distractor]
        : [widget.distractor, widget.target];

    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              for (final l in shadows)
                Expanded(
                  child: DragTarget<String>(
                    onWillAcceptWithDetails: (_) => !_solved,
                    onAcceptWithDetails: (d) {
                      final ok = l.id == widget.target.id;
                      if (ok) setState(() => _solved = true);
                      widget.onChecked(ok);
                    },
                    builder: (context, candidate, _) {
                      final filled = _solved && l.id == widget.target.id;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: candidate.isNotEmpty
                              ? AppColors.goldLight.withValues(alpha: 0.5)
                              : const Color(0xFFE0F2FE),
                          borderRadius: AppRadii.cardRadius,
                          border: Border.all(
                            color: filled
                                ? AppColors.success
                                : AppColors.woodLight,
                            width: 4,
                          ),
                        ),
                        child: Center(
                          child: ArabicText(
                            l.arabic,
                            fontSize: 96,
                            height: 1.6,
                            color: filled
                                ? AppColors.success
                                : const Color(0xFF94A3B8)
                                      .withValues(alpha: 0.55),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: _solved
              ? const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 80,
                )
              : Draggable<String>(
                  data: widget.target.id,
                  feedback: Material(
                    color: Colors.transparent,
                    child: _Tile(letter: widget.target, lifted: true),
                  ),
                  childWhenDragging: Opacity(
                    opacity: 0.3,
                    child: _Tile(letter: widget.target),
                  ),
                  child: _Tile(letter: widget.target),
                ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.letter, this.lifted = false});
  final LetterModel letter;
  final bool lifted;

  @override
  Widget build(BuildContext context) => Container(
    width: 110,
    height: 110,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.goldLight, AppColors.gold],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: AppRadii.cardRadius,
      border: Border.all(color: AppColors.woodLight, width: 4),
      boxShadow: lifted
          ? const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 16,
                offset: Offset(0, 10),
              ),
            ]
          : softShadow(const Color(0x44000000)),
    ),
    child: Center(
      child: ArabicText(
        letter.arabic,
        fontSize: 64,
        height: 1.5,
        color: AppColors.ink,
      ),
    ),
  );
}

extension on DotZone {
  /// Bölgenin hafif renkli zemini.
  Color get tint => switch (this) {
    DotZone.above => const Color(0x553A86FF),
    DotZone.inside => const Color(0x55FFBE0B),
    DotZone.below => const Color(0x55FF4D9D),
    DotZone.none => const Color(0x00000000),
  };
}
