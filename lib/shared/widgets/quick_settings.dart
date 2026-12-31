import '../../core/app_version.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/voice_lines.dart';
import '../../models/user_progress_model.dart';
import 'explorer_avatar.dart';
import 'guide_characters.dart';
import 'name_entry.dart';
import 'parental_gate.dart';

/// Haritada ve yetişkin ana sayfasında göze çarpan "Ayarlar" düğmesi.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key, this.compact = false});

  /// Dar ekranlarda yalnızca simge.
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ayarlar',
    child: GestureDetector(
      key: const Key('settings_button'),
      onTap: () => showQuickSettings(context),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFA855F7), Color(0xFFEC4899)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Color(0xFF86198F), offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.settings_rounded, color: Colors.white, size: 24),
            if (!compact) ...[
              const SizedBox(width: 6),
              const Text(
                'Ayarlar',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Tek ekranda: rehber karakter, ad, kim öğreniyor (yaş / yetişkin), kaşif,
/// ses ve ebeveyn paneli. Çocuk da büyük de kolayca değiştirebilir.
Future<void> showQuickSettings(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => const _QuickSettingsSheet(),
);

class _QuickSettingsSheet extends ConsumerWidget {
  const _QuickSettingsSheet();

  void _pickGuide(WidgetRef ref, GuideCharacter g) {
    ref.read(progressProvider.notifier).setGuide(g);
    final name = ref.read(progressProvider).callName;
    ref
        .read(audioServiceProvider)
        .speakGuide(
          'Merhaba $name! Ben ${ref.read(progressProvider).guideName(g)}. '
          'Bundan sonra seninle birlikte öğreneceğim!',
          key: '',
          fallbackKey: VoiceLines.praiseGeneric.key,
        );
  }

  Future<void> _pickLearner(
    BuildContext context,
    WidgetRef ref,
    AgeMode? mode,
  ) async {
    final n = ref.read(progressProvider.notifier);
    final p = ref.read(progressProvider);
    if (mode == null) {
      if (p.adult) return;
      Navigator.of(context).pop();
      n.setAdult(true);
      return;
    }
    if (p.adult) {
      Navigator.of(context).pop();
      n.setAgeMode(mode);
      n.setAdult(false);
      return;
    }
    n.setAgeMode(mode);
  }

  /// Seçili rehbere kullanıcının istediği adı verir.
  Future<void> _renameGuide(
    BuildContext context,
    WidgetRef ref,
    GuideCharacter g,
  ) async {
    final c = TextEditingController(
      text: ref.read(progressProvider).guideName(g),
    );
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rehberin adı'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GuidePortrait(guide: g, size: 90),
            const SizedBox(height: 8),
            TextField(
              key: const Key('guide_name_field'),
              controller: c,
              autofocus: true,
              maxLength: 24,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: g.displayName,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (v) => Navigator.of(ctx).pop(v),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(''),
            child: Text('Varsayılan: ${g.displayName}'),
          ),
          FilledButton(
            key: const Key('guide_name_save'),
            onPressed: () => Navigator.of(ctx).pop(c.text),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    c.dispose();
    if (result == null) return;
    ref.read(progressProvider.notifier).setGuideName(g, result);
    final p = ref.read(progressProvider);
    ref
        .read(audioServiceProvider)
        .speakGuide(
          'Bundan sonra benim adım ${p.guideName(g)}!',
          key: '',
          fallbackKey: VoiceLines.praiseGeneric.key,
        );
  }

  Future<void> _openParent(BuildContext context) async {
    final router = GoRouter.of(context);
    final nav = Navigator.of(context);
    nav.pop();
    if (await showParentalGate(nav.context)) router.push(AppRoutes.parent);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final n = ref.read(progressProvider.notifier);
    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scroll) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF7AE), Color(0xFFFFE4F1)],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          children: [
            Center(
              child: Container(
                width: 50,
                height: 6,
                decoration: BoxDecoration(
                  color: const Color(0x33000000),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Ayarlar',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFFBE185D),
              ),
            ),
            const _Title('Rehberini seç', Icons.face_retouching_natural),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                for (final g in GuideCharacter.values)
                  _ChoiceCard(
                    key: Key('guide_${g.name}'),
                    selected: p.guide == g,
                    color: _guideColors[g.index],
                    onTap: () => _pickGuide(ref, g),
                    label: p.guideName(g),
                    child: GuidePortrait(guide: g, size: 76),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            _Row(
              key: const Key('guide_rename'),
              color: _guideColors[p.guide.index],
              icon: Icons.edit_rounded,
              text: 'Rehberin adı: ${p.guideName()}  ·  Değiştir',
              onTap: () => _renameGuide(context, ref, p.guide),
            ),
            const _Title('Kim öğreniyor?', Icons.school_rounded),
            Row(
              children: [
                for (final (mode, label, sub, color) in [
                  (AgeMode.little, 'Minik', '4–6 yaş', const Color(0xFF22C55E)),
                  (AgeMode.big, 'Usta', '7–10 yaş', const Color(0xFF3B82F6)),
                  (null, 'Yetişkin', 'Büyükler', const Color(0xFFF97316)),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _ChoiceCard(
                        key: Key('learner_${mode?.name ?? 'adult'}'),
                        selected: mode == null
                            ? p.adult
                            : !p.adult && p.ageMode == mode,
                        color: color,
                        onTap: () => _pickLearner(context, ref, mode),
                        label: label,
                        child: Column(
                          children: [
                            Icon(
                              mode == null
                                  ? Icons.menu_book_rounded
                                  : mode == AgeMode.little
                                  ? Icons.child_care_rounded
                                  : Icons.emoji_people_rounded,
                              size: 40,
                              color: color,
                            ),
                            Text(
                              sub,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const _Title('Adın', Icons.badge_rounded),
            _Row(
              color: const Color(0xFFEC4899),
              icon: Icons.edit_rounded,
              text: p.hasName ? p.childName : 'Adını yaz',
              onTap: () => askChildName(context),
            ),
            if (!p.adult) ...[
              const _Title('Kaşifin', Icons.explore_rounded),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final a in ExplorerAvatar.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: _ChoiceCard(
                        selected: p.avatar == a,
                        color: a == ExplorerAvatar.elif
                            ? const Color(0xFFEC4899)
                            : const Color(0xFF3B82F6),
                        onTap: () => n.setAvatar(a),
                        label: a.displayName,
                        child: ExplorerAvatarView(avatar: a, size: 70),
                      ),
                    ),
                ],
              ),
            ],
            const _Title('Ses', Icons.volume_up_rounded),
            _Switch(
              label: 'Sesli rehber',
              value: p.voiceGuidance,
              onChanged: n.setVoiceGuidance,
            ),
            _Switch(
              label: 'Efekt sesleri',
              value: p.soundEffects,
              onChanged: n.setSoundEffects,
            ),
            const SizedBox(height: 14),
            _Row(
              key: const Key('parent_area'),
              color: AppColors.wood,
              icon: Icons.lock_rounded,
              text: 'Ebeveyn Paneli (rapor ve diğer ayarlar)',
              semanticLabel: 'Ebeveyn alanı',
              onTap: () => _openParent(context),
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text(
                'Sürüm $kAppVersion',
                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _guideColors = [
    Color(0xFF8B5A2B),
    Color(0xFFEC4899),
    Color(0xFF059669),
    Color(0xFFF97316),
    Color(0xFF2563EB),
    Color(0xFFE11D48),
  ];
}

class _Title extends StatelessWidget {
  const _Title(this.text, this.icon);
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Row(
      children: [
        Icon(icon, color: const Color(0xFF7C3AED)),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Color(0xFF7C3AED),
          ),
        ),
      ],
    ),
  );
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    super.key,
    required this.selected,
    required this.color,
    required this.onTap,
    required this.label,
    required this.child,
  });

  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 104,
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
        decoration: BoxDecoration(
          color: selected ? Color.lerp(Colors.white, color, 0.2) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? color : const Color(0x22000000),
            width: selected ? 4 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: selected ? color : const Color(0x22000000),
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: selected ? AppColors.deep(color) : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.color,
    required this.icon,
    required this.text,
    required this.onTap,
    this.semanticLabel,
  });

  final Color color;
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel ?? text,
    excludeSemantics: semanticLabel != null,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color, width: 3),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color),
          ],
        ),
      ),
    ),
  );
}

class _Switch extends StatelessWidget {
  const _Switch({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    value: value,
    onChanged: onChanged,
    activeThumbColor: const Color(0xFFEC4899),
    title: Text(
      label,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    ),
  );
}
