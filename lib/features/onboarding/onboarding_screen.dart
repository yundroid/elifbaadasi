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
import '../../core/app_version.dart';

/// İlk açılış: kim öğrenecek (üç büyük giriş) → (çocuksa) kaşif → ad.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Step { who, avatar, name }

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  final _name = TextEditingController();
  int _page = 0;
  ExplorerAvatar? _avatar;
  AgeMode? _mode;
  bool _adult = false;

  List<_Step> get _steps => [_Step.who, if (!_adult) _Step.avatar, _Step.name];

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
    _Step.who => VoiceLines.onboarding[0],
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
                        _Step.who => _WhoPage(
                          selected: _mode,
                          adult: _adult,
                          onSelect: (m, adult) {
                            setState(() {
                              _mode = m;
                              _adult = adult;
                            });
                            // Seçim görünsün, sonra kendiliğinden ilerle.
                            Future<void>.delayed(
                              const Duration(milliseconds: 350),
                              () {
                                if (mounted && _page == 0) _next();
                              },
                            );
                          },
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
            GuidePortrait(guide: guide, size: 130),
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
                  label: ref.watch(progressProvider).guideName(g),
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
            ref.watch(progressProvider).guideName(),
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

class _WhoPage extends StatelessWidget {
  const _WhoPage({
    required this.selected,
    required this.adult,
    required this.onSelect,
  });

  final AgeMode? selected;
  final bool adult;
  final void Function(AgeMode mode, bool adult) onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
      child: Column(
        children: [
          const SizedBox(width: 110, height: 110, child: _BigOwl()),
          Text(
            'Elif-Ba Adası',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: Colors.white,
              shadows: const [
                Shadow(color: Color(0x88000000), offset: Offset(0, 3)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Kim öğrenecek? Kendine uygun girişi seç.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.sand,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          _EntryCard(
            key: const Key('entry_little'),
            selected: selected == AgeMode.little && !adult,
            colors: const [Color(0xFFFF7EB3), Color(0xFFFF9F43)],
            guide: GuideCharacter.cat,
            title: 'Minik Kaşif',
            badge: '4–6 yaş',
            subtitle: 'Sesli rehber, kolay oyunlar, bol renk',
            onTap: () => onSelect(AgeMode.little, false),
          ),
          _EntryCard(
            key: const Key('entry_big'),
            selected: selected == AgeMode.big && !adult,
            colors: const [Color(0xFF4FACFE), Color(0xFF7C3AED)],
            guide: GuideCharacter.owl,
            title: 'Usta Kaşif',
            badge: '7–10 yaş',
            subtitle: 'Hızlı oyunlar, harf çizimi, kelimeler',
            onTap: () => onSelect(AgeMode.big, false),
          ),
          _EntryCard(
            key: const Key('entry_adult'),
            selected: adult,
            colors: const [Color(0xFF10B981), Color(0xFF0E7490)],
            guide: GuideCharacter.teacherM,
            title: 'Yetişkin',
            badge: 'Büyükler',
            subtitle: 'Kur’an okumayı sıfırdan, sayfa sayfa kendim öğreneceğim',
            onTap: () => onSelect(AgeMode.big, true),
          ),
          const SizedBox(height: 6),
          const Text(
            'Sonra Ayarlar’dan istediğin zaman değiştirebilirsin.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Sürüm $kAppVersion',
            key: Key('app_version'),
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// İlk açılıştaki büyük, renkli giriş kartı.
class _EntryCard extends StatelessWidget {
  const _EntryCard({
    super.key,
    required this.selected,
    required this.colors,
    required this.guide,
    required this.title,
    required this.badge,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final List<Color> colors;
  final GuideCharacter guide;
  final String title;
  final String badge;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$title, $badge',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: selected ? 1.04 : 1,
          duration: const Duration(milliseconds: 200),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 7),
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: selected ? AppColors.goldLight : Colors.white,
                width: selected ? 6 : 4,
              ),
              boxShadow: [
                BoxShadow(
                  color: colors.last.withValues(alpha: 0.5),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0x40FFFFFF),
                    shape: BoxShape.circle,
                  ),
                  child: GuidePortrait(guide: guide, size: 76),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              shadows: [
                                Shadow(
                                  color: Color(0x55000000),
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                color: AppColors.deep(colors.last),
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.arrow_forward_ios_rounded,
                  color: Colors.white,
                  size: selected ? 34 : 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
