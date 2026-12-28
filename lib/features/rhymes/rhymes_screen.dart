import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../data/rhymes_data.dart';
import '../../data/voice_lines.dart';
import '../../models/island_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/ambient_clock.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../../shared/widgets/wooden_button.dart';

const _rhymeColors = [
  Color(0xFFF97316),
  Color(0xFF22C55E),
  Color(0xFF3B82F6),
  Color(0xFFEC4899),
  Color(0xFFA855F7),
  Color(0xFF14B8A6),
  Color(0xFFEAB308),
  Color(0xFFEF4444),
  Color(0xFF6366F1),
  Color(0xFF84CC16),
];

/// Bütün tekerlemeler.
class RhymesListScreen extends StatelessWidget {
  const RhymesListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AdventureScaffold(
      title: 'Tekerlemeler',
      bottom: MascotGuide(
        message: VoiceLines.rhymesIntro.text,
        audioKey: VoiceLines.rhymesIntro.key,
        size: 72,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: RhymesData.all.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final r = RhymesData.all[i];
          final color = _rhymeColors[i % _rhymeColors.length];
          return Semantics(
            button: true,
            label: 'Tekerleme: ${r.title}',
            child: GestureDetector(
              key: Key('rhyme_${r.id}'),
              onTap: () => context.push(AppRoutes.rhyme(r.id)),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: AppRadii.cardRadius,
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: const [
                    BoxShadow(color: Color(0x33000000), offset: Offset(0, 5)),
                  ],
                ),
                child: Row(
                  children: [
                    Text(r.emoji, style: const TextStyle(fontSize: 38)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        r.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.play_circle_fill_rounded,
                      color: Colors.white,
                      size: 44,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

enum _PlayMode { idle, listen, together }

/// Tek tekerleme: dizeler karaoke gibi sırayla parlar. "Birlikte Söyle"
/// modunda her dizeden sonra çocuğa tekrar etmesi için süre tanınır.
class RhymeScreen extends ConsumerStatefulWidget {
  const RhymeScreen({super.key, required this.rhymeId});
  final String rhymeId;

  @override
  ConsumerState<RhymeScreen> createState() => _RhymeScreenState();
}

class _RhymeScreenState extends ConsumerState<RhymeScreen> {
  late final Rhyme _rhyme = RhymesData.byId(widget.rhymeId);
  late final AudioService _audio;
  int _current = -1;
  bool _yourTurn = false;
  _PlayMode _mode = _PlayMode.idle;
  int _token = 0;
  int _rounds = 0;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
  }

  @override
  void dispose() {
    _token++;
    _audio.stopVoice();
    super.dispose();
  }

  Future<void> _stop() async {
    _token++;
    await _audio.stopVoice();
    if (!mounted) return;
    setState(() {
      _mode = _PlayMode.idle;
      _current = -1;
      _yourTurn = false;
    });
  }

  Future<void> _play(_PlayMode mode, {int from = 0}) async {
    final token = ++_token;
    await _audio.stopVoice();
    setState(() {
      _mode = mode;
      _yourTurn = false;
    });
    for (var i = from; i < _rhyme.lines.length; i++) {
      if (!mounted || token != _token) return;
      setState(() {
        _current = i;
        _yourTurn = false;
      });
      final line = _rhyme.line(i);
      await _audio.playRhymeLine(line.text, line.key);
      if (!mounted || token != _token) return;
      if (mode == _PlayMode.together) {
        // Çocuk dizeyi tekrar etsin: dize uzunluğuna göre bekle.
        setState(() => _yourTurn = true);
        if (i == from) {
          await _audio.playRhymeLine(
            VoiceLines.rhymesYourTurn.text,
            VoiceLines.rhymesYourTurn.key,
          );
        }
        final words = line.text.split(' ').length;
        await Future<void>.delayed(Duration(milliseconds: 1400 + words * 420));
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }
    if (!mounted || token != _token) return;
    _audio.playSfx(Sfx.star);
    setState(() {
      _mode = _PlayMode.idle;
      _yourTurn = false;
      _current = -1;
      _rounds++;
    });
  }

  void _tapLine(int i) {
    if (_mode != _PlayMode.idle) return;
    final token = ++_token;
    setState(() => _current = i);
    final line = _rhyme.line(i);
    _audio.playRhymeLine(line.text, line.key).then((_) {
      if (mounted && token == _token) setState(() => _current = -1);
    });
  }

  List<String> get _letterIds {
    final id = _rhyme.islandId;
    if (id == null) return const [];
    final island = CurriculumRepository.island(id);
    return island.section == IslandSection.letters ? island.unitIds : const [];
  }

  @override
  Widget build(BuildContext context) {
    final playing = _mode != _PlayMode.idle;
    final arabic = _current >= 0 ? _rhyme.lines[_current].arabic : null;
    final letters = _letterIds;
    return AdventureScaffold(
      title: _rhyme.title,
      trailing: _rounds > 0
          ? Text(
              '🎵 ×$_rounds',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            )
          : null,
      bottom: Row(
        children: [
          Expanded(
            child: playing
                ? WoodenButton(
                    label: 'Dur',
                    icon: Icons.stop_rounded,
                    color: AppColors.error,
                    darkColor: const Color(0xFFB91C1C),
                    expand: true,
                    onPressed: _stop,
                  )
                : WoodenButton(
                    key: const Key('rhyme_listen'),
                    label: 'Dinle',
                    icon: Icons.headphones_rounded,
                    expand: true,
                    onPressed: () => _play(_PlayMode.listen),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: WoodenButton(
              key: const Key('rhyme_together'),
              label: 'Birlikte Söyle',
              icon: Icons.record_voice_over_rounded,
              color: const Color(0xFFA855F7),
              darkColor: const Color(0xFF7E22CE),
              expand: true,
              onPressed: playing ? null : () => _play(_PlayMode.together),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Sahne: dans eden notalar ve o dizenin harfleri.
          SizedBox(
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: AmbientBuilder(
                      builder: (context, t) => CustomPaint(
                        painter: _NotesPainter(t: t, active: playing),
                      ),
                    ),
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (c, a) =>
                      ScaleTransition(scale: a, child: c),
                  child: _yourTurn
                      ? const _YourTurnBadge(key: ValueKey('turn'))
                      : arabic != null
                      ? Container(
                          key: ValueKey('ar$_current'),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: AppColors.gold, width: 4),
                          ),
                          child: ArabicText(
                            arabic,
                            fontSize: 54,
                            height: 1.6,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        )
                      : Text(
                          _rhyme.emoji,
                          key: const ValueKey('emoji'),
                          style: const TextStyle(fontSize: 64),
                        ),
                ),
              ],
            ),
          ),
          if (letters.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final id in letters)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _LetterChip(
                          arabic: CurriculumRepository.letter(id).arabic,
                          onTap: () => _audio.playLetter(
                            CurriculumRepository.letter(id),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              itemCount: _rhyme.lines.length,
              itemBuilder: (context, i) {
                final on = i == _current;
                return GestureDetector(
                  onTap: () => _tapLine(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: on
                          ? AppColors.gold
                          : Colors.white.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: on ? Colors.white : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          on ? '🎤' : '♪',
                          style: TextStyle(
                            fontSize: 20,
                            color: _rhymeColors[i % _rhymeColors.length],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 220),
                            style: Theme.of(context).textTheme.titleLarge!
                                .copyWith(
                                  fontSize: on ? 23 : 20,
                                  fontWeight: on
                                      ? FontWeight.w900
                                      : FontWeight.w700,
                                  color: AppColors.ink,
                                  height: 1.25,
                                ),
                            child: Text(_rhyme.lines[i].text),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LetterChip extends StatelessWidget {
  const _LetterChip({required this.arabic, required this.onTap});
  final String arabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.gold, width: 3),
      ),
      child: ArabicText(
        arabic,
        fontSize: 30,
        height: 1.4,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    ),
  );
}

class _YourTurnBadge extends StatelessWidget {
  const _YourTurnBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFFA855F7),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: Colors.white, width: 4),
    ),
    child: const Text(
      '🗣️ Şimdi sen söyle!',
      style: TextStyle(
        color: Colors.white,
        fontSize: 26,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

class _NotesPainter extends CustomPainter {
  _NotesPainter({required this.t, required this.active});
  final double t;
  final bool active;

  static const _notes = ['♪', '♫', '♩', '♬'];

  @override
  void paint(Canvas canvas, Size size) {
    const count = 8;
    for (var i = 0; i < count; i++) {
      final speed = active ? 0.35 : 0.12;
      final phase = (t * speed + i / count) % 1.0;
      final x = size.width * (0.06 + 0.88 * ((i * 0.37) % 1.0));
      final y = size.height * (1 - phase);
      final sway = math.sin((t * 2 + i) * 1.3) * 10;
      final opacity = math.sin(phase * math.pi).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: _notes[i % _notes.length],
          style: TextStyle(
            fontSize: 22 + (i % 3) * 6.0,
            color: _rhymeColors[i % _rhymeColors.length].withValues(
              alpha: opacity * (active ? 1 : 0.6),
            ),
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x + sway - tp.width / 2, y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_NotesPainter old) => old.t != t || old.active != active;
}
