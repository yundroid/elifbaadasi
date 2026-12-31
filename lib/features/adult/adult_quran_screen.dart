import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/services/audio_service.dart';
import '../../data/curriculum_data.dart';
import '../../models/surah_model.dart';
import '../../shared/widgets/arabic_text.dart';
import '../surahs/read_aloud_sheet.dart';

const _green = Color(0xFF166534);
const _paper = Color(0xFFFFFDF7);
const _ink = Color(0xFF1F2937);
const _muted = Color(0xFF6B7280);

/// Yetişkinler için sade okuma bölümü: namaz duaları, sureler ve seçme
/// ayetler. Ada, oyun ya da çocuk süsü yoktur; düz bir kitap sayfasıdır.
class AdultQuranScreen extends ConsumerWidget {
  const AdultQuranScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final duas = CurriculumRepository.surahs.where((s) => s.isDua).toList();
    final surahs = CurriculumRepository.surahs.where((s) => !s.isDua).toList();
    final ayahs = CurriculumRepository.practiceAyahs;

    Widget section(String title, String note, List<SurahModel> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 2),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _green,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            note,
            style: const TextStyle(fontSize: 14, color: _muted),
          ),
        ),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: Colors.white,
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  key: Key('reading_${items[i].id}'),
                  onTap: () =>
                      context.push(AppRoutes.adultReading(items[i].id)),
                  leading: SizedBox(
                    width: 32,
                    child: Text(
                      '${i + 1}.',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _muted,
                      ),
                    ),
                  ),
                  title: Text(
                    items[i].title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  subtitle: Text(
                    '${items[i].ayahs.length} '
                    '${items[i].isDua ? 'bölüm' : 'satır'}'
                    '${p.starsFor(items[i].id) > 0 ? ' · okundu ✓' : ''}',
                    style: const TextStyle(fontSize: 13, color: _muted),
                  ),
                  trailing: ArabicText(
                    items[i].arabicTitle,
                    fontSize: 22,
                    height: 1.4,
                    color: _green,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: const Text('Kur’an-ı Kerim ve Dualar'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          section(
            'Namaz Duaları',
            'Namazdaki sırasıyla: Sübhaneke’den Kunut dualarına.',
            duas,
          ),
          section('Sureler', 'Fâtiha ve namazda okunan kısa sureler.', surahs),
          section(
            'Seçme Ayetler',
            'Okuma pratiği için uzun ayetler, anlam bölümlerine ayrılmış.',
            ayahs,
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Text(
              'Metinler mushaf imlâsına yakın yazılmıştır. Okurken emin '
              'olamadığınız yerleri bir hocaya danışınız.',
              style: TextStyle(fontSize: 13, color: _muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tek bir sure ya da duanın sade okuma sayfası.
class AdultReadingScreen extends ConsumerStatefulWidget {
  const AdultReadingScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<AdultReadingScreen> createState() => _AdultReadingState();
}

class _AdultReadingState extends ConsumerState<AdultReadingScreen> {
  late final SurahModel _s = CurriculumRepository.reading(widget.id);
  late final AudioService _audio;
  bool _reading = true;
  bool _meaning = true;
  int? _playing;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
  }

  @override
  void dispose() {
    _run++;
    _audio.stopVoice();
    super.dispose();
  }

  Future<void> _play(int from, {bool all = false}) async {
    final run = ++_run;
    for (var i = from; i < _s.ayahs.length; i++) {
      if (!mounted || run != _run) return;
      setState(() => _playing = i);
      await _audio.playAyah(_s, _s.ayahs[i]);
      if (!all) break;
    }
    if (mounted && run == _run) setState(() => _playing = null);
  }

  void _stop() {
    _run++;
    _audio.stopVoice();
    setState(() => _playing = null);
  }

  @override
  Widget build(BuildContext context) {
    final done = ref.watch(progressProvider.select((p) => p.starsFor(_s.id)));
    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: Text(_s.title),
        actions: [
          IconButton(
            key: const Key('reading_play_all'),
            tooltip: _playing == null ? 'Baştan dinle' : 'Durdur',
            icon: Icon(
              _playing == null ? Icons.play_arrow_rounded : Icons.stop_rounded,
            ),
            onPressed: _playing == null ? () => _play(0, all: true) : _stop,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Center(
            child: ArabicText(
              _s.arabicTitle,
              fontSize: 34,
              height: 1.8,
              color: _green,
            ),
          ),
          Text(
            _s.summary,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: _muted, height: 1.4),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilterChip(
                label: const Text('Okunuş'),
                selected: _reading,
                onSelected: (v) => setState(() => _reading = v),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Meal'),
                selected: _meaning,
                onSelected: (v) => setState(() => _meaning = v),
              ),
            ],
          ),
          const Divider(height: 28),
          for (var i = 0; i < _s.ayahs.length; i++)
            _AyahBlock(
              ayah: _s.ayahs[i],
              index: i,
              active: _playing == i,
              showReading: _reading,
              showMeaning: _meaning,
              onPlay: () => _play(i),
              onRead: () {
                _stop();
                showReadAloud(context, surah: _s, ayah: _s.ayahs[i]);
              },
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('reading_done'),
            style: FilledButton.styleFrom(
              backgroundColor: _green,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () {
              ref.read(progressProvider.notifier).recordUnit(_s.id, 3);
              Navigator.of(context).maybePop();
            },
            icon: const Icon(Icons.check_rounded),
            label: Text(done > 0 ? 'Yine okudum' : 'Okudum, tamamladım'),
          ),
        ],
      ),
    );
  }
}

class _AyahBlock extends StatelessWidget {
  const _AyahBlock({
    required this.ayah,
    required this.index,
    required this.active,
    required this.showReading,
    required this.showMeaning,
    required this.onPlay,
    required this.onRead,
  });

  final AyahModel ayah;
  final int index;
  final bool active;
  final bool showReading;
  final bool showMeaning;
  final VoidCallback onPlay;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFF0FDF4) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active ? _green : const Color(0xFFE5E7EB),
          width: active ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '${index + 1}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _muted,
                ),
              ),
              const Spacer(),
              IconButton(
                key: Key('reading_listen_${index + 1}'),
                tooltip: 'Dinle',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.volume_up_rounded, color: _green),
                onPressed: onPlay,
              ),
              IconButton(
                key: Key('reading_mic_${index + 1}'),
                tooltip: 'Okuyuşumu kontrol et',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.mic_none_rounded, color: _green),
                onPressed: onRead,
              ),
            ],
          ),
          ArabicText(
            ayah.arabic,
            fontSize: 30,
            height: 2.1,
            color: _ink,
            textAlign: TextAlign.right,
          ),
          if (showReading)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                ayah.transliteration,
                style: const TextStyle(
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFF374151),
                ),
              ),
            ),
          if (showMeaning)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                ayah.meaning,
                style: const TextStyle(fontSize: 15, color: _muted),
              ),
            ),
        ],
      ),
    );
  }
}
