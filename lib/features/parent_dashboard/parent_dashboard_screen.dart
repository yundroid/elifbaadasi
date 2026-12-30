import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../data/curriculum_data.dart';
import '../../models/island_model.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/adventure_scaffold.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/confetti_overlay.dart';
import '../../shared/widgets/explorer_avatar.dart';
import '../../shared/widgets/name_entry.dart';

/// Ebeveyn kilidi arkasındaki "Gelişim Raporu" ve ayarlar.
class ParentDashboardScreen extends ConsumerWidget {
  const ParentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final notifier = ref.read(progressProvider.notifier);
    final islands = CurriculumRepository.islands;
    final learnedLetters = CurriculumRepository.letters
        .where((l) => p.starsFor(l.id) > 0)
        .length;

    final hardest =
        (p.mistakesByUnit.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
            .take(5)
            .toList();

    return AdventureScaffold(
      title: 'Ebeveyn Paneli',
      background: OceanBackgroundStyle.sand,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- Özet -----------------------------------------------------------
          _Section(
            title: 'Gelişim Raporu',
            icon: Icons.insights_rounded,
            child: Column(
              children: [
                Row(
                  children: [
                    if (p.avatar != null)
                      ExplorerAvatarView(avatar: p.avatar!, size: 56),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            explorerTitle(p),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            p.ageMode.label,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          if (p.lastPlayedAt != null)
                            Text(
                              'Son oyun: ${_date(p.lastPlayedAt!)}',
                              style: const TextStyle(fontSize: 13),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _Stat(
                      label: 'Toplam yıldız',
                      value: '${p.totalStars}',
                      icon: Icons.star_rounded,
                    ),
                    _Stat(
                      label: 'Öğrenilen harf',
                      value:
                          '$learnedLetters / ${CurriculumRepository.letters.length}',
                      icon: Icons.abc_rounded,
                    ),
                    _Stat(
                      label: 'Tamamlanan ada',
                      value: '${p.completedIslands.length} / ${islands.length}',
                      icon: Icons.landscape_rounded,
                    ),
                    _Stat(
                      label: 'Doğruluk',
                      value: '%${(p.accuracy * 100).round()}',
                      icon: Icons.check_circle_rounded,
                    ),
                    _Stat(
                      label: 'Oyun süresi',
                      value: '${p.minutesPlayed} dk',
                      icon: Icons.timer_rounded,
                    ),
                    _Stat(
                      label: 'Doğru / yanlış',
                      value: '${p.correctAnswers} / ${p.wrongAnswers}',
                      icon: Icons.quiz_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // --- Adalar ---------------------------------------------------------
          _Section(
            title: 'Adalar',
            icon: Icons.map_rounded,
            child: Column(
              children: [
                for (final island in islands)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(
                      island.emoji,
                      style: const TextStyle(fontSize: 28),
                    ),
                    title: Text(
                      '${island.number}. ${island.title}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(island.section.label),
                    trailing: p.completedIslands.contains(island.id)
                        ? StarRow(
                            stars: IslandRules.islandStars(p, island),
                            size: 18,
                          )
                        : Icon(
                            IslandRules.isUnlocked(p, island)
                                ? Icons.hourglass_top_rounded
                                : Icons.lock_rounded,
                            color: const Color(0xFF94A3B8),
                          ),
                  ),
              ],
            ),
          ),

          // --- Harf tablosu ---------------------------------------------------
          _Section(
            title: 'Harf Tablosu',
            icon: Icons.grid_view_rounded,
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final l in CurriculumRepository.letters)
                    Container(
                      width: 58,
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        color: p.starsFor(l.id) > 0
                            ? const Color(0xFFD1FAE5)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (p.mistakesByUnit[l.id] ?? 0) >= 3
                              ? AppColors.error
                              : AppColors.woodLight,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          ArabicText(l.arabic, fontSize: 26, height: 1.6),
                          StarRow(stars: p.starsFor(l.id), size: 11),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          if (hardest.isNotEmpty)
            _Section(
              title: 'Tekrar Önerisi',
              icon: Icons.lightbulb_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'En çok zorlanılan konular:',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  for (final e in hardest)
                    Text(
                      '• ${_unitName(e.key)} — ${e.value} hata',
                      style: const TextStyle(fontSize: 15),
                    ),
                ],
              ),
            ),

          // --- Ayarlar --------------------------------------------------------
          _Section(
            title: 'Ayarlar',
            icon: Icons.settings_rounded,
            child: Column(
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Yaş modu',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Yetişkin modu'),
                  subtitle: const Text(
                    'Oyunsuz, sayfa sayfa anlatım ve bölüm sınavları',
                  ),
                  value: p.adult,
                  onChanged: notifier.setAdult,
                ),
                SegmentedButton<AgeMode>(
                  segments: const [
                    ButtonSegment(
                      value: AgeMode.little,
                      label: Text('4–6 yaş'),
                    ),
                    ButtonSegment(value: AgeMode.big, label: Text('7–10 yaş')),
                  ],
                  selected: {p.ageMode},
                  onSelectionChanged: (s) => notifier.setAgeMode(s.first),
                ),
                const SizedBox(height: 12),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Kaşif',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 6),
                SegmentedButton<ExplorerAvatar>(
                  segments: const [
                    ButtonSegment(
                      value: ExplorerAvatar.elif,
                      label: Text('Elif'),
                    ),
                    ButtonSegment(
                      value: ExplorerAvatar.kerem,
                      label: Text('Kerem'),
                    ),
                  ],
                  selected: {if (p.avatar != null) p.avatar!},
                  emptySelectionAllowed: true,
                  onSelectionChanged: (s) {
                    if (s.isNotEmpty) notifier.setAvatar(s.first);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.badge_rounded),
                  title: const Text('Çocuğun adı'),
                  subtitle: Text(p.hasName ? p.childName : 'Henüz yazılmadı'),
                  trailing: const Icon(Icons.edit_rounded),
                  onTap: () => askChildName(context),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sesli yönlendirme (rehber karakter)'),
                  value: p.voiceGuidance,
                  onChanged: notifier.setVoiceGuidance,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Efekt sesleri'),
                  value: p.soundEffects,
                  onChanged: notifier.setSoundEffects,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Türkçe okunuşu göster'),
                  value: p.showTransliteration,
                  onChanged: notifier.setShowTransliteration,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tüm adaları aç'),
                  subtitle: const Text('Sırayı beklemeden her bölüme erişim'),
                  value: p.unlockAll,
                  onChanged: notifier.setUnlockAll,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                  ),
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('İlerlemeyi sıfırla'),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Emin misiniz?'),
                        content: const Text(
                          'Tüm yıldızlar ve açılan adalar silinecek. Bu işlem geri alınamaz.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('Vazgeç'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Sıfırla'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) await notifier.resetProgress();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  static String _unitName(String id) {
    final letter = CurriculumRepository.tryLetter(id);
    if (letter != null) return '${letter.name} (${letter.arabic})';
    for (final h in CurriculumRepository.harakatLessons) {
      if (h.id == id) return h.title;
    }
    for (final w in CurriculumRepository.words) {
      if (w.id == id) return 'Kelime: ${w.reading}';
    }
    for (final s in CurriculumRepository.surahs) {
      if (s.id == id) return s.title;
    }
    return id;
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.child,
  });
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: AppRadii.cardRadius,
      border: Border.all(color: AppColors.woodLight, width: 3),
      boxShadow: softShadow(const Color(0x22000000)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.woodLight),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.sand,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Icon(icon, color: AppColors.gold, size: 28),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
