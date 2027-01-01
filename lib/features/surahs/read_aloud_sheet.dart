import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/recitation_checker.dart';
import '../../core/services/speech_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/voice_lines.dart';
import '../../models/surah_model.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/guide_characters.dart';
import '../../shared/widgets/mascot_guide_widget.dart';

/// "Ben okuyayım": çocuk ayeti yüksek sesle okur, telefon dinler; doğru
/// okunan kelimeler yeşil, yanlış ya da atlanan kelimeler kırmızı yanar ve
/// rehber karakter doğrusunu dinletir.
Future<void> showReadAloud(
  BuildContext context, {
  required SurahModel surah,
  required AyahModel ayah,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ReadAloudSheet(surah: surah, ayah: ayah),
  );
}

enum _Phase { idle, preparing, listening, result, unavailable }

class ReadAloudSheet extends ConsumerStatefulWidget {
  const ReadAloudSheet({super.key, required this.surah, required this.ayah});
  final SurahModel surah;
  final AyahModel ayah;

  @override
  ConsumerState<ReadAloudSheet> createState() => _ReadAloudSheetState();
}

class _ReadAloudSheetState extends ConsumerState<ReadAloudSheet>
    with SingleTickerProviderStateMixin {
  late final AudioService _audio = ref.read(audioServiceProvider);
  final _speech = SpeechService.instance;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  _Phase _phase = _Phase.idle;
  String _heard = '';
  final _level = ValueNotifier<double>(0);
  List<WordResult>? _results;
  String _message = VoiceLines.readIntro.text;
  int _tries = 0;
  bool _finished = false;

  List<String> get _words => widget.ayah.words;

  @override
  void initState() {
    super.initState();
    _say(VoiceLines.readIntro);
  }

  @override
  void dispose() {
    _pulse.dispose();
    _level.dispose();
    _speech.stop();
    _audio.stopVoice();
    super.dispose();
  }

  void _say(VoiceLine line) {
    setState(() => _message = line.text);
    _audio.speakGuide(line.text, key: line.key);
  }

  Future<void> _start() async {
    await _audio.stopVoice();
    setState(() {
      _phase = _Phase.preparing;
      _heard = '';
      _results = null;
      _finished = false;
    });
    final ok = await _speech.prepare();
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _phase = _Phase.unavailable;
        _message =
            '${_speech.lastError ?? 'Konuşma tanıma açılamadı.'} '
            'Ayarlardan mikrofon iznini ver; Android’de “Google” uygulaması, '
            'iPhone’da Dikte açık olmalı.';
      });
      return;
    }
    setState(() {
      _phase = _Phase.listening;
      _message =
          'Dinliyorum… Hazır olunca okumaya başla. Duraklayabilirsin, '
          'seni beklerim. Bitince kırmızı düğmeye bas.';
    });
    _pulse.repeat(reverse: true);
    await _speech.listen(
      onText: (text, isFinal) {
        if (!mounted) return;
        setState(() => _heard = text);
      },
      onLevel: (v) => _level.value = v,
      onDone: () {
        // Bazı cihazlar son sonucu göndermeden durur.
        Future<void>.delayed(const Duration(milliseconds: 400), () {
          if (mounted && _phase == _Phase.listening) _finish();
        });
      },
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted && _phase == _Phase.listening) _finish();
    });
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _pulse
      ..stop()
      ..value = 0;
    final r = RecitationChecker.check(_words, _heard);
    _tries++;
    setState(() {
      _phase = _Phase.result;
      _results = r;
    });
    final wrong = r.where((x) => x == WordResult.wrong).length;
    final missing = r.where((x) => x == WordResult.missing).length;
    if (_heard.trim().isEmpty) {
      _audio.playSfx(Sfx.wrong);
      final why = _speech.lastError;
      if (why != null) {
        setState(() => _message = why);
        _audio.speakGuide(why);
      } else if (_speech.heardSound) {
        _say(VoiceLines.readUnclear);
      } else {
        _say(VoiceLines.readNothing);
      }
    } else if (wrong == 0 && missing == 0) {
      _audio.playSfx(Sfx.star);
      _say(VoiceLines.readPerfect);
    } else if (wrong > 0) {
      _audio.playSfx(Sfx.wrong);
      _say(VoiceLines.readRetry);
    } else {
      _say(VoiceLines.readMissing);
    }
  }

  Future<void> _listenCorrect() async {
    await _speech.stop();
    _audio.playAyah(widget.surah, widget.ayah);
  }

  Color _wordColor(int i) {
    final r = _results;
    if (r == null || i >= r.length) return AppColors.ink;
    return switch (r[i]) {
      WordResult.correct => const Color(0xFF059669),
      WordResult.wrong => AppColors.error,
      WordResult.missing => const Color(0xFF94A3B8),
    };
  }

  Color _wordBg(int i) {
    final r = _results;
    if (r == null || i >= r.length) return Colors.transparent;
    return switch (r[i]) {
      WordResult.correct => const Color(0xFFD1FAE5),
      WordResult.wrong => const Color(0xFFFEE2E2),
      WordResult.missing => const Color(0xFFF1F5F9),
    };
  }

  @override
  Widget build(BuildContext context) {
    final guide = ref.watch(progressProvider.select((p) => p.guide));
    // Yetişkinlerde karakter yok: sade bir okuma kontrolü.
    final adult = ref.watch(progressProvider.select((p) => p.adult));
    final r = _results;
    final perfect = r != null && r.every((x) => x == WordResult.correct);
    final mood = switch (_phase) {
      _Phase.result when perfect => MascotMood.happy,
      _Phase.result || _Phase.unavailable => MascotMood.oops,
      _Phase.listening => MascotMood.talking,
      _ => MascotMood.happy,
    };

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFFFFBEB),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.fog,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (!adult) ...[
                    GuidePortrait(guide: guide, size: 64, mood: mood),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.sandDark, width: 2),
                      ),
                      child: Text(
                        _message,
                        key: const Key('read_message'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Ayet: okunduktan sonra kelime kelime renklenir
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: AppRadii.cardRadius,
                  border: Border.all(color: AppColors.woodLight, width: 3),
                ),
                child: Column(
                  children: [
                    Text(
                      '${widget.surah.title} · ${widget.ayah.number}. ayet',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.woodLight,
                      ),
                    ),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (var i = 0; i < _words.length; i++)
                            AnimatedContainer(
                              duration: Duration(milliseconds: 250 + i * 60),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _wordBg(i),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ArabicText(
                                _words[i],
                                fontSize: 32,
                                height: 2,
                                color: _wordColor(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      widget.ayah.transliteration,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w700,
                        color: AppColors.oceanDeep,
                      ),
                    ),
                  ],
                ),
              ),
              if (r != null) ...[
                const SizedBox(height: 8),
                _Legend(results: r),
              ],
              if (_heard.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Duyduğum: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    Flexible(
                      child: ArabicText(
                        _heard,
                        fontSize: 20,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Center(child: _micButton()),
              if (_phase == _Phase.listening) _levelBar(),
              const SizedBox(height: 12),
              if (_phase == _Phase.result) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('read_listen_correct'),
                        onPressed: _listenCorrect,
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('Doğrusunu dinle'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('read_again'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.success,
                        ),
                        onPressed: _start,
                        icon: const Icon(Icons.replay_rounded),
                        label: Text(_tries > 1 ? 'Bir daha' : 'Tekrar oku'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              const Text(
                'Not: Telefon kelimeleri dinler; yalnızca harekesi farklı '
                'okunan kelimeleri (ör. “ehad” yerine “ehid”) her zaman '
                'yakalayamaz. Harekeleri bir hocayla da kontrol edin.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF78716C)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Mikrofona ses geldiğini gösteren çubuk: "telefon beni duyuyor mu?"
  /// sorusunun cevabı.
  Widget _levelBar() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: ValueListenableBuilder<double>(
      valueListenable: _level,
      builder: (context, v, _) => Column(
        children: [
          SizedBox(
            width: 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                key: const Key('read_level'),
                value: v.clamp(0.04, 1.0),
                minHeight: 10,
                backgroundColor: const Color(0xFFE7E5E4),
                color: AppColors.success,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            v > 0.3 ? 'Sesin geliyor' : 'Mikrofon açık',
            style: const TextStyle(fontSize: 12, color: Color(0xFF78716C)),
          ),
        ],
      ),
    ),
  );

  Widget _micButton() {
    final listening = _phase == _Phase.listening;
    final busy = _phase == _Phase.preparing;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final t = _pulse.value;
        return Container(
          padding: EdgeInsets.all(8 + 10 * t),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (listening ? AppColors.error : AppColors.success).withValues(
              alpha: 0.18 + 0.1 * t,
            ),
          ),
          child: child,
        );
      },
      child: Semantics(
        button: true,
        label: listening ? 'Dinlemeyi bitir' : 'Okumaya başla',
        child: GestureDetector(
          key: const Key('read_mic'),
          onTap: busy ? null : (listening ? _stopListening : _start),
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: listening
                    ? const [Color(0xFFF87171), Color(0xFFDC2626)]
                    : const [Color(0xFF34D399), Color(0xFF059669)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: softShadow(const Color(0x55000000)),
            ),
            child: busy
                ? const Padding(
                    padding: EdgeInsets.all(26),
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 4,
                    ),
                  )
                : Icon(
                    listening ? Icons.stop_rounded : Icons.mic_rounded,
                    size: 46,
                    color: Colors.white,
                  ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.results});
  final List<WordResult> results;

  @override
  Widget build(BuildContext context) {
    int n(WordResult w) => results.where((x) => x == w).length;
    Widget chip(Color c, String label, int count) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.deep(c)),
      ),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        chip(AppColors.success, 'Doğru', n(WordResult.correct)),
        chip(AppColors.error, 'Yanlış', n(WordResult.wrong)),
        chip(const Color(0xFF64748B), 'Eksik', n(WordResult.missing)),
      ],
    );
  }
}
