import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../data/voice_lines.dart';
import '../../models/user_progress_model.dart';
import 'explorer_avatar.dart';
import 'wooden_button.dart';

/// Çocuğun adını yazdığı kocaman, renkli kutu.
class NameField extends StatelessWidget {
  const NameField({
    super.key,
    required this.controller,
    this.onSubmitted,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('name_field'),
      controller: controller,
      autofocus: autofocus,
      textAlign: TextAlign.center,
      textCapitalization: TextCapitalization.words,
      maxLength: 16,
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(r"[a-zA-ZçğıöşüÇĞİÖŞÜâîûÂÎÛ' ]"),
        ),
      ],
      style: const TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w900,
        color: AppColors.ink,
      ),
      decoration: InputDecoration(
        counterText: '',
        hintText: 'Adın',
        hintStyle: const TextStyle(color: Color(0x553B2410)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: AppColors.goldLight, width: 5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: Color(0xFFEC4899), width: 5),
        ),
      ),
      onSubmitted: onSubmitted,
    );
  }
}

/// Adı henüz olmayan çocuğa haritada bir kez sorulur.
Future<void> askChildName(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0xAA0E7490),
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => const _NameDialog(),
    transitionBuilder: (_, a, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
      child: child,
    ),
  );
}

class _NameDialog extends ConsumerStatefulWidget {
  const _NameDialog();

  @override
  ConsumerState<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends ConsumerState<_NameDialog> {
  final _c = TextEditingController();

  @override
  void initState() {
    super.initState();
    _c.text = ref.read(progressProvider).childName;
    _c.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    if (_c.text.trim().isEmpty) return;
    ref.read(progressProvider.notifier).setChildName(_c.text);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final avatar = ref.watch(progressProvider.select((p) => p.avatar));
    return Center(
      child: SingleChildScrollView(
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF7AE), Color(0xFFFFD6E8)],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFEC4899), width: 6),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (avatar != null)
                  ExplorerAvatarView(avatar: avatar, size: 96),
                const SizedBox(height: 8),
                const Text(
                  'Senin adın ne?',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFBE185D),
                  ),
                ),
                const SizedBox(height: 14),
                NameField(
                  controller: _c,
                  autofocus: true,
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 16),
                WoodenButton.green(
                  label: 'Tamam',
                  icon: Icons.check_rounded,
                  onPressed: _c.text.trim().isEmpty ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kaşifin adı ile birlikte küçük bir isim etiketi.
String explorerTitle(UserProgress p) =>
    p.hasName ? p.childName.trim() : 'Kaşif ${p.avatar?.displayName ?? ''}';

/// Ders ve seviye sonunda baykuşun çocuğa adıyla övgüsü (yazılı ve sesli).
class PersonalPraise extends ConsumerStatefulWidget {
  const PersonalPraise({super.key, this.color = const Color(0xFFBE185D)});
  final Color color;

  @override
  ConsumerState<PersonalPraise> createState() => _PersonalPraiseState();
}

class _PersonalPraiseState extends ConsumerState<PersonalPraise> {
  late final VoiceLine _line = VoiceLines.praise(ref.read(progressProvider));

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      ref
          .read(audioServiceProvider)
          .speakGuide(_line.text, fallbackKey: _line.fallbackKey);
    });
  }

  @override
  Widget build(BuildContext context) => Text(
    _line.text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w900,
      color: widget.color,
    ),
  );
}
