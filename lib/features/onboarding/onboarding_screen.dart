import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../data/voice_lines.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/explorer_avatar.dart';
import '../../shared/widgets/guide_characters.dart';
import '../../shared/widgets/mascot_guide_widget.dart';
import '../../shared/widgets/name_entry.dart';
import '../../shared/widgets/wooden_button.dart';

/// İlk açılış: hoş geldin → kim öğrenecek → (çocuksa) kaşif → ad.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Step { welcome, who, avatar, name }

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  final _name = TextEditingController();
  int _page = 0;
  ExplorerAvatar? _avatar;
  AgeMode? _mode;
  bool _adult = false;

  List<_Step> get _steps => [
    _Step.welcome,
    _Step.who,
    if (!_adult) _Step.avatar,
    _Step.name,
  ];

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  void _go(int page) {
    FocusScope.of(context).unfocus();
    setState(() => _page = page);
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  void _next() => _go(_page + 1);

  void _finish() {
    ref
        .read(progressProvider.notifier)
        .completeOnboarding(
          _adult ? null : _avatar!,
          _mode ?? AgeMode.big,
          name: _name.text,
          adult: _adult,
        );
    // Yönlendirici profil oluşunca haritaya geçer.
  }

  VoiceLine _lineFor(_Step step) => switch (step) {
    _Step.welcome => VoiceLines.onboarding[0],
    _Step.who => VoiceLines.onboarding[2],
    _Step.avatar => VoiceLines.onboarding[1],
    _Step.name => _adult ? VoiceLines.adultAskName : VoiceLines.askName,
  };

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final line = _lineFor(steps[_page]);
    return Scaffold(
      body: OceanBackground(
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),
              _Dots(count: steps.length, index: _page),
              Expanded(
                child: PageView(
                  controller: _pages,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final step in steps)
                      switch (step) {
                        _Step.welcome => _WelcomePage(onNext: _next),
                        _Step.who => _AgePage(
                          selected: _mode,
                          adult: _adult,
                          onSelect: (m, adult) => setState(() {
                            _mode = m;
                            _adult = adult;
                          }),
                          onFinish: _mode == null ? null : _next,
                        ),
                        _Step.avatar => _AvatarPage(
                          selected: _avatar,
                          onSelect: (a) => setState(() => _avatar = a),
                          onNext: _avatar == null ? null : _next,
                        ),
                        _Step.name => _NamePage(
                          controller: _name,
                          adult: _adult,
                          avatar: _avatar,
                          onFinish: _name.text.trim().isEmpty ? null : _finish,
                        ),
                      },
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: MascotGuide(
                    key: ValueKey('${steps[_page]}'),
                    message: line.text,
                    audioKey: line.key,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NamePage extends ConsumerWidget {
  const _NamePage({
    required this.controller,
    required this.adult,
    required this.avatar,
    required this.onFinish,
  });

  final TextEditingController controller;
  final bool adult;
  final ExplorerAvatar? avatar;
  final VoidCallback? onFinish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guide = ref.watch(progressProvider.select((p) => p.guide));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 12),
          if (avatar != null)
            ExplorerAvatarView(avatar: avatar!, size: 150, fullBody: true)
          else
            const Text('📖', style: TextStyle(fontSize: 90)),
          const SizedBox(height: 12),
          _PageTitle(adult ? 'Adınız nedir?' : 'Senin adın ne?'),
          const SizedBox(height: 18),
          NameField(
            controller: controller,
            onSubmitted: (_) => onFinish?.call(),
          ),
          const SizedBox(height: 18),
          _PageTitle(adult ? 'Rehberinizi seçin' : 'Rehberini seç'),
          const SizedBox(height: 8),
          // Seçilen rehber hemen aşağıdaki konuşma balonunda da görünür.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final g in GuideCharacter.values)
                Semantics(
                  button: true,
                  selected: g == guide,
                  label: g.displayName,
                  child: GestureDetector(
                    onTap: () =>
                        ref.read(progressProvider.notifier).setGuide(g),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: g == guide
                            ? AppColors.goldLight
                            : const Color(0x33FFFFFF),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: g == guide ? Colors.white : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: GuidePortrait(guide: g, size: 58),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            guide.displayName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 18),
          WoodenButton.green(
            label: adult ? 'Öğrenmeye Başla' : 'Maceraya Başla',
            icon: Icons.sailing_rounded,
            onPressed: onFinish,
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: i == index ? 28 : 12,
          height: 12,
          decoration: BoxDecoration(
            color: i <= index ? AppColors.goldLight : const Color(0x55FFFFFF),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
    ],
  );
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onNext});
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(width: 180, height: 180, child: _BigOwl()),
          const SizedBox(height: 12),
          Text(
            'Elif-Ba Adası',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: Colors.white,
              shadows: const [
                Shadow(color: Color(0x88000000), offset: Offset(0, 3)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Harfleri keşfet, adaları fethet!',
            style: TextStyle(
              color: AppColors.sand,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 32),
          WoodenButton.green(
            label: 'Başlayalım',
            icon: Icons.play_arrow_rounded,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

class _BigOwl extends StatefulWidget {
  const _BigOwl();

  @override
  State<_BigOwl> createState() => _BigOwlState();
}

class _BigOwlState extends State<_BigOwl> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) => CustomPaint(
      painter: OwlPainter(mood: MascotMood.happy, phase: _c.value, flap: 0.3),
    ),
  );
}

class _AvatarPage extends StatelessWidget {
  const _AvatarPage({
    required this.selected,
    required this.onSelect,
    required this.onNext,
  });

  final ExplorerAvatar? selected;
  final ValueChanged<ExplorerAvatar> onSelect;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _PageTitle('Kaşifini Seç'),
          const SizedBox(height: 20),
          Row(
            children: [
              for (final a in ExplorerAvatar.values)
                Expanded(
                  child: _ChoiceCard(
                    selected: selected == a,
                    onTap: () => onSelect(a),
                    child: Column(
                      children: [
                        ExplorerAvatarView(
                          avatar: a,
                          size: 190,
                          fullBody: true,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          a.displayName,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 28),
          WoodenButton.green(
            label: 'Devam',
            icon: Icons.arrow_forward_rounded,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

class _AgePage extends StatelessWidget {
  const _AgePage({
    required this.selected,
    required this.adult,
    required this.onSelect,
    required this.onFinish,
  });

  final AgeMode? selected;
  final bool adult;
  final void Function(AgeMode mode, bool adult) onSelect;
  final VoidCallback? onFinish;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const _PageTitle('Kim Öğrenecek?'),
          const SizedBox(height: 16),
          _ChoiceCard(
            selected: selected == AgeMode.little,
            onTap: () => onSelect(AgeMode.little, false),
            child: const _ModeInfo(
              emoji: '🐣',
              title: '4–6 Yaş · Minik Kaşif',
              lines: [
                'Sesli yönlendirme',
                'Kolay çizim',
                '6 kartlı hafıza oyunu',
              ],
            ),
          ),
          const SizedBox(height: 12),
          _ChoiceCard(
            selected: selected == AgeMode.big && !adult,
            onTap: () => onSelect(AgeMode.big, false),
            child: const _ModeInfo(
              emoji: '🦅',
              title: '7–10 Yaş · Usta Kaşif',
              lines: [
                'Hızlı geçişler',
                'Hassas harf çizimi',
                '8 kart ve kelime bulmacaları',
              ],
            ),
          ),
          const SizedBox(height: 12),
          _ChoiceCard(
            selected: adult,
            onTap: () => onSelect(AgeMode.big, true),
            child: const _ModeInfo(
              emoji: '🧑‍🏫',
              title: 'Yetişkin',
              lines: [
                'Anne, baba ve büyükler için',
                'Oyunsuz, sayfa sayfa hızlı anlatım',
                'Her bölüm sonunda kısa sınav',
              ],
            ),
          ),
          const SizedBox(height: 24),
          WoodenButton.green(
            label: 'Devam',
            icon: Icons.arrow_forward_rounded,
            onPressed: onFinish,
          ),
        ],
      ),
    );
  }
}

class _ModeInfo extends StatelessWidget {
  const _ModeInfo({
    required this.emoji,
    required this.title,
    required this.lines,
  });
  final String emoji;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(emoji, style: const TextStyle(fontSize: 52)),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            for (final l in lines)
              Text(
                '• $l',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _PageTitle extends StatelessWidget {
  const _PageTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
      color: Colors.white,
      shadows: const [Shadow(color: Color(0x88000000), offset: Offset(0, 3))],
    ),
  );
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.selected,
    required this.onTap,
    required this.child,
  });
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.04 : 1,
        duration: const Duration(milliseconds: 200),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.all(6),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.sand,
            borderRadius: AppRadii.cardRadius,
            border: Border.all(
              color: selected ? AppColors.gold : AppColors.woodLight,
              width: selected ? 6 : 4,
            ),
            boxShadow: softShadow(
              selected ? AppColors.gold : AppColors.wood.withValues(alpha: 0.5),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
