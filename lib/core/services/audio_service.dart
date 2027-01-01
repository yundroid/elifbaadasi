import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../models/lesson_unit_model.dart';
import '../../models/surah_model.dart';
import '../../models/user_progress_model.dart';
import 'asset_registry.dart';

/// Kısa efekt sesleri. Dosyalar: `assets/audio/sfx/<ad>.mp3`
enum Sfx { tap, correct, wrong, pop, star, flip, unlock, whoosh }

/// Uygulamanın tek ses merkezi.
///
/// * Efekt sesleri düşük gecikmeli oynatıcılara önceden yüklenir (pre-cache).
/// * Harf, hece, kelime, ayet ve maskot sesleri için önce kayıtlı ses dosyası
///   aranır; yoksa cihazın metin okuma motoruna (TTS: ar-SA / tr-TR) düşülür.
/// * Hiçbiri yoksa sessizce devam edilir; uygulama asla kırılmaz.
class AudioService {
  AudioService();

  static const _sfxDir = 'assets/audio/sfx';
  static const _lettersDir = 'assets/audio/letters';
  static const _guideDir = 'assets/audio/guide';
  static const _harakatDir = 'assets/audio/harakat';
  static const _wordsDir = 'assets/audio/words';
  static const _surahsDir = 'assets/audio/surahs';

  final Map<Sfx, AudioPlayer> _sfxPlayers = {};
  AudioPlayer? _voicePlayer;
  FlutterTts? _tts;

  bool soundEffects = true;
  bool voiceGuidance = true;

  /// Seçili rehber: Türkçe cümleler onun ses tonuyla okunur.
  GuideCharacter guide = GuideCharacter.owl;

  /// Yetişkin modunda rehber çocuksu değil, olgun ve sohbet eder gibi konuşur.
  bool adult = false;

  /// Yaş modu: küçüklere daha yavaş ve sıcak konuşulur.
  AgeMode ageMode = AgeMode.little;

  /// Cihazdaki en kaliteli Türkçe sesler (varsa erkek / kadın ayrı).
  Map<String, String>? _trVoice;
  Map<String, String>? _trMale;
  Map<String, String>? _trFemale;
  String? _currentVoice;

  /// Rehbere, yaşa ve moda göre ses perdesi ve hızı. Cihazın Türkçe sesi
  /// kullanılır: kedi ince ve tatlı, hoca kalın, öğretmen kadın tonunda,
  /// baykuş sıcak. Küçüklere yavaş, büyüklere doğal hızda konuşulur;
  /// yetişkinlerde perdeler doğal sese yakın tutulur.
  (double pitch, double rate) voiceProfile() {
    final hasMale = _trMale != null;
    if (adult) {
      return switch (guide) {
        GuideCharacter.teacherM => (hasMale ? 1.0 : 0.88, 0.5),
        GuideCharacter.teacherF => (1.05, 0.5),
        GuideCharacter.cat => (1.15, 0.5),
        GuideCharacter.rose => (1.1, 0.5),
        _ => (1.0, 0.5),
      };
    }
    final (pitch, rate) = switch (guide) {
      GuideCharacter.owl => (1.1, 0.47),
      GuideCharacter.teacherF => (1.18, 0.47),
      GuideCharacter.teacherM => (hasMale ? 0.95 : 0.8, 0.46),
      GuideCharacter.cat => (1.5, 0.49),
      GuideCharacter.book => (1.0, 0.46),
      GuideCharacter.rose => (1.3, 0.48),
    };
    return (pitch, ageMode == AgeMode.little ? rate - 0.04 : rate);
  }

  Map<String, String>? get _voiceForGuide => switch (guide) {
    GuideCharacter.teacherM => _trMale ?? _trVoice,
    GuideCharacter.teacherF || GuideCharacter.rose => _trFemale ?? _trVoice,
    _ => _trVoice,
  };

  bool _arabicTts = false;
  bool _turkishTts = false;
  bool _initialized = false;

  /// Her yeni konuşma bir öncekini iptal eder.
  int _voiceToken = 0;
  Completer<void>? _pending;
  void Function(int start, int end)? _ttsProgress;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await AssetRegistry.load();
    await _setupAudioContext();
    await _preloadSfx();
    await _initTts();
    unawaited(_warmUp());
  }

  /// Efekt ve konuşma oynatıcıları birbirini susturmasın: Android'de her
  /// oynatıcı varsayılan olarak "ses odağı" ister ve odağı kaybeden oynatıcı
  /// duraklar. Doğru/yanlış efekti çalınca harf sesinin yarıda kesilmesinin
  /// sebebi buydu. Bütün oynatıcılar birbirine karışarak çalar.
  static final _mixContext = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  Future<void> _setupAudioContext() async {
    try {
      await AudioPlayer.global.setAudioContext(_mixContext);
      final voice = AudioPlayer(playerId: 'voice');
      await voice.setAudioContext(_mixContext);
      await voice.setReleaseMode(ReleaseMode.stop);
      _voicePlayer = voice;
    } catch (e) {
      debugPrint('Ses ayarı yapılamadı: $e');
    }
  }

  /// Harf, hece, kelime ve rehber seslerini arka planda önbelleğe alır; ilk
  /// dokunuşta dosya kopyalanırken oluşan gecikme ("ses geriden geliyor")
  /// ortadan kalkar.
  Future<void> _warmUp() async {
    final files = [
      for (final p in AssetRegistry.all)
        if (p.endsWith('.mp3') &&
            (p.startsWith(_lettersDir) ||
                p.startsWith(_harakatDir) ||
                p.startsWith(_wordsDir) ||
                p.startsWith(_guideDir)))
          _relative(p),
    ];
    for (var i = 0; i < files.length; i += 20) {
      try {
        await AudioCache.instance.loadAll(files.skip(i).take(20).toList());
      } catch (e) {
        debugPrint('Sesler önbelleğe alınamadı: $e');
      }
    }
  }

  Future<void> _preloadSfx() async {
    for (final sfx in Sfx.values) {
      final path = '$_sfxDir/${sfx.name}.mp3';
      if (!AssetRegistry.has(path)) continue;
      try {
        final player = AudioPlayer(playerId: 'sfx_${sfx.name}');
        await player.setAudioContext(_mixContext);
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource(_relative(path)));
        _sfxPlayers[sfx] = player;
      } catch (e) {
        debugPrint('SFX yüklenemedi ($path): $e');
      }
    }
  }

  Future<void> _initTts() async {
    try {
      final tts = FlutterTts();
      await tts.awaitSpeakCompletion(true);
      await tts.setVolume(1.0);
      await tts.setPitch(1.1);
      _arabicTts =
          await _isAvailable(tts, 'ar-SA') || await _isAvailable(tts, 'ar');
      _turkishTts =
          await _isAvailable(tts, 'tr-TR') || await _isAvailable(tts, 'tr');
      if (_turkishTts) await _pickTurkishVoices(tts);
      tts.setProgressHandler((text, start, end, word) {
        _ttsProgress?.call(start, end);
      });
      _tts = tts;
    } catch (e) {
      debugPrint('TTS başlatılamadı: $e');
    }
  }

  /// Bilgisayar gibi duyulan varsayılan ses yerine cihazdaki en kaliteli
  /// Türkçe sesi seçer (internetsiz çalışanlar öncelikli). iPhone sesleri
  /// cinsiyet bilgisi verir; erkek ve kadın rehberler ona göre konuşur.
  Future<void> _pickTurkishVoices(FlutterTts tts) async {
    try {
      final raw = await tts.getVoices;
      if (raw is! List) return;
      double score(Map m) {
        final q = '${m['quality'] ?? ''}'.toLowerCase();
        var s = switch (q) {
          'very high' || 'premium' => 4.0,
          'high' || 'enhanced' => 3.0,
          'normal' || 'default' => 2.0,
          _ => 1.0,
        };
        if ('${m['network_required']}' == '1') s -= 0.5;
        return s;
      }

      final tr = [
        for (final v in raw)
          if (v is Map &&
              '${v['locale']}'
                  .toLowerCase()
                  .replaceAll('_', '-')
                  .startsWith('tr'))
            v,
      ]..sort((a, b) => score(b).compareTo(score(a)));
      if (tr.isEmpty) return;
      Map<String, String> pick(Map v) => {
        'name': '${v['name']}',
        'locale': '${v['locale']}',
      };
      _trVoice = pick(tr.first);
      for (final v in tr) {
        final g = '${v['gender'] ?? ''}'.toLowerCase();
        if (g.contains('female')) {
          _trFemale ??= pick(v);
        } else if (g.contains('male')) {
          _trMale ??= pick(v);
        }
      }
    } catch (e) {
      debugPrint('Türkçe sesler listelenemedi: $e');
    }
  }

  Future<bool> _isAvailable(FlutterTts tts, String lang) async {
    try {
      final r = await tts.isLanguageAvailable(lang);
      return r == true || r == 1;
    } catch (_) {
      return false;
    }
  }

  /// audioplayers AssetSource yolları "assets/" önekini kendisi ekler.
  static String _relative(String path) =>
      path.startsWith('assets/') ? path.substring('assets/'.length) : path;

  // ---------------------------------------------------------------------------
  // Efektler
  // ---------------------------------------------------------------------------

  Future<void> playSfx(Sfx sfx) async {
    if (!soundEffects) return;
    final player = _sfxPlayers[sfx];
    if (player == null) {
      // Yedek: sistem tıklaması + dokunsal geri bildirim.
      switch (sfx) {
        case Sfx.wrong:
          unawaited(HapticFeedback.heavyImpact());
        case Sfx.correct || Sfx.star || Sfx.unlock:
          unawaited(HapticFeedback.mediumImpact());
        default:
          unawaited(HapticFeedback.selectionClick());
      }
      unawaited(SystemSound.play(SystemSoundType.click));
      return;
    }
    try {
      await player.stop();
      await player.resume();
    } catch (e) {
      debugPrint('SFX çalınamadı: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Konuşma / içerik sesleri
  // ---------------------------------------------------------------------------

  Future<void> playLetter(LetterModel letter) => _playOrSpeak(
    assetPath: '$_lettersDir/${letter.id}.mp3',
    text: letter.arabicName,
    arabic: true,
  );

  Future<void> playSyllable(SyllableExample example) => _playOrSpeak(
    assetPath: '$_harakatDir/${example.id}.mp3',
    text: example.arabic,
    arabic: true,
  );

  Future<void> playWord(WordModel word) => _playOrSpeak(
    assetPath: '$_wordsDir/${word.id}.mp3',
    text: word.arabic,
    arabic: true,
  );

  /// Bilge Baykuş'un Türkçe yönlendirmesi.
  ///
  /// Çocuğun adını içeren cümlelerin kaydı olamaz: [key] verilmez, cümle
  /// cihazın Türkçe sesiyle okunur. Cihazda Türkçe ses yoksa adsız kayıtlı
  /// [fallbackKey] çalınır.
  Future<void> speakGuide(
    String text, {
    String? key,
    String? fallbackKey,
  }) async {
    if (!voiceGuidance) return;
    if (key != null && key.isEmpty) key = null;
    if (key == null && fallbackKey != null && !_turkishTts) key = fallbackKey;
    final done = Completer<void>();
    _guideDone = done;
    try {
      await _playOrSpeak(
        assetPath: key == null ? null : _guideAsset(key),
        text: text,
        arabic: false,
      );
    } finally {
      if (!done.isCompleted) done.complete();
    }
  }

  /// Önce seçili rehberin kendi sesiyle kaydı (`assets/audio/guide/<rehber>/`),
  /// yoksa ortak kayıt, o da yoksa cihazın sesi.
  String _guideAsset(String key) {
    final own = '$_guideDir/${guide.name}/$key.mp3';
    return AssetRegistry.has(own) ? own : '$_guideDir/$key.mp3';
  }

  Completer<void>? _guideDone;

  /// Ekran açılışında baykuşun yönergesi bitince [then] çağrılır. Önceden
  /// sabit 2,6 saniye bekleniyordu: uzun yönergeler yarıda kesiliyor, kısa
  /// olanlardan sonra harf sesi geç geliyordu.
  Future<void> afterIntro(
    void Function() then, {
    Duration max = const Duration(seconds: 9),
  }) async {
    // Baykuş ilk karede konuşmaya başlar; onu yakalamak için kısa bekleme.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final g = _guideDone;
    if (g != null && !g.isCompleted) {
      await g.future.timeout(max, onTimeout: () {});
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    then();
  }

  /// Bir ayeti çalar; karaoke için okunan kelimenin sırasını [onWord] ile bildirir.
  Future<void> playAyah(
    SurahModel surah,
    AyahModel ayah, {
    ValueChanged<int>? onWord,
    double rate = 1.0,
  }) async {
    final token = await _beginVoice();
    final words = ayah.words;
    final path = '$_surahsDir/${surah.id}_${ayah.number}.mp3';

    if (AssetRegistry.has(path)) {
      await _playAssetWithKaraoke(path, words, token, onWord);
      return;
    }

    if (_tts != null && _arabicTts) {
      await _speakWithKaraoke(ayah.arabic, words, token, onWord, rate);
      return;
    }

    // Hiç ses yoksa: tahmini sürelerle sadece vurguyu yürüt.
    await _runEstimatedKaraoke(words, token, onWord, perWordMs: 650);
  }

  /// Oyun başlarken o oyunda çalınacak sesleri önceden hazırlar; ilk
  /// dokunuşta dosya kopyalanırken oluşan gecikme ortadan kalkar.
  Future<void> prefetch(Iterable<String> assetPaths) async {
    final files = [
      for (final p in assetPaths)
        if (AssetRegistry.has(p)) _relative(p),
    ];
    if (files.isEmpty) return;
    try {
      await AudioCache.instance.loadAll(files);
    } catch (e) {
      debugPrint('Sesler önceden yüklenemedi: $e');
    }
  }

  static String letterPath(LetterModel l) => '$_lettersDir/${l.id}.mp3';
  static String syllablePath(SyllableExample s) => '$_harakatDir/${s.id}.mp3';
  static String wordPath(WordModel w) => '$_wordsDir/${w.id}.mp3';
  static String guidePath(String key) => '$_guideDir/$key.mp3';

  Future<void> stopVoice() async {
    _voiceToken++;
    _ttsProgress = null;
    _completePending();
    // Zaten susan oynatıcıyı durdurmak her seste gecikme ekliyordu.
    if (_voiceBusy) {
      _voiceBusy = false;
      try {
        await _voicePlayer?.stop();
      } catch (_) {}
    }
    if (_ttsBusy) {
      _ttsBusy = false;
      try {
        await _tts?.stop();
      } catch (_) {}
    }
  }

  bool _voiceBusy = false;
  bool _ttsBusy = false;
  String? _ttsLang;
  double? _ttsRate;
  double? _ttsPitch;

  Future<void> _ttsSetup(
    FlutterTts tts,
    String lang,
    double rate, {
    double pitch = 1.0,
  }) async {
    if (_ttsPitch != pitch) {
      await tts.setPitch(pitch);
      _ttsPitch = pitch;
    }
    if (_ttsLang != lang) {
      await tts.setLanguage(lang);
      _ttsLang = lang;
      _currentVoice = null;
    }
    if (lang.startsWith('tr')) {
      final v = _voiceForGuide;
      if (v != null && v['name'] != _currentVoice) {
        try {
          await tts.setVoice(v);
          _currentVoice = v['name'];
        } catch (_) {}
      }
    }
    if (_ttsRate != rate) {
      await tts.setSpeechRate(rate);
      _ttsRate = rate;
    }
  }

  Future<void> dispose() async {
    await stopVoice();
    for (final p in _sfxPlayers.values) {
      await p.dispose();
    }
    await _voicePlayer?.dispose();
  }

  // ---------------------------------------------------------------------------
  // İç yardımcılar
  // ---------------------------------------------------------------------------

  Future<int> _beginVoice() async {
    await stopVoice();
    return _voiceToken;
  }

  bool _alive(int token) => token == _voiceToken;

  void _completePending() {
    final p = _pending;
    _pending = null;
    if (p != null && !p.isCompleted) p.complete();
  }

  Future<void> _playOrSpeak({
    required String? assetPath,
    required String text,
    required bool arabic,
  }) async {
    final token = await _beginVoice();
    if (assetPath != null && AssetRegistry.has(assetPath)) {
      if (await _playAsset(assetPath, token)) return;
      // Dosya bozuksa ya da çalınamadıysa sessiz kalmak yerine TTS'e düş.
      if (!_alive(token)) return;
    }
    await _speak(text, arabic: arabic, token: token);
  }

  AudioPlayer get _voice => _voicePlayer ??= AudioPlayer(playerId: 'voice');

  /// Dosya çalındıysa `true`, hata olduysa `false` döner.
  Future<bool> _playAsset(String path, int token) async {
    final completer = Completer<void>();
    _pending = completer;
    StreamSubscription<void>? sub;
    try {
      final player = _voice;
      sub = player.onPlayerComplete.listen((_) => _completePending());
      _voiceBusy = true;
      await player.play(AssetSource(_relative(path)));
      if (!_alive(token)) return true;
      // Bitiş olayı bazı cihazlarda gecikebilir ya da hiç gelmez; dosyanın
      // süresinden biraz fazla bekleyip devam et ki oyun takılmasın.
      Duration? length;
      try {
        length = await player.getDuration();
      } catch (_) {}
      final wait = length == null || length == Duration.zero
          ? const Duration(seconds: 8)
          : length + const Duration(milliseconds: 600);
      await completer.future.timeout(wait, onTimeout: () {});
      if (_alive(token)) _voiceBusy = false;
      return true;
    } catch (e) {
      debugPrint('Ses çalınamadı ($path): $e');
      return false;
    } finally {
      await sub?.cancel();
    }
  }

  Future<void> _speak(
    String text, {
    required bool arabic,
    required int token,
  }) async {
    final tts = _tts;
    final available = arabic ? _arabicTts : _turkishTts;
    if (tts == null || !available || !_alive(token)) return;
    try {
      final (pitch, rate) = arabic ? (1.0, 0.35) : voiceProfile();
      await _ttsSetup(tts, arabic ? 'ar-SA' : 'tr-TR', rate, pitch: pitch);
      if (!_alive(token)) return;
      _ttsBusy = true;
      await tts.speak(text);
      if (_alive(token)) _ttsBusy = false;
    } catch (e) {
      debugPrint('TTS konuşamadı: $e');
    }
  }

  /// Kelime uzunluğuna göre ağırlıklı zaman çizelgesi (0..1 aralığında
  /// her kelimenin bitiş oranı).
  static List<double> wordTimeline(List<String> words) {
    final weights = words.map((w) => w.runes.length + 2).toList();
    final total = weights.fold<int>(0, (a, b) => a + b);
    var acc = 0;
    return [for (final w in weights) (acc += w) / (total == 0 ? 1 : total)];
  }

  static int wordIndexAt(List<double> timeline, double progress) {
    for (var i = 0; i < timeline.length; i++) {
      if (progress <= timeline[i]) return i;
    }
    return timeline.length - 1;
  }

  Future<void> _playAssetWithKaraoke(
    String path,
    List<String> words,
    int token,
    ValueChanged<int>? onWord,
  ) async {
    final timeline = wordTimeline(words);
    final player = _voice;
    StreamSubscription<Duration>? posSub;
    Duration? duration;
    var last = -1;
    try {
      posSub = player.onPositionChanged.listen((pos) async {
        duration ??= await player.getDuration();
        final d = duration;
        if (d == null || d.inMilliseconds == 0 || !_alive(token)) return;
        final idx = wordIndexAt(
          timeline,
          pos.inMilliseconds / d.inMilliseconds,
        );
        if (idx != last) {
          last = idx;
          onWord?.call(idx);
        }
      });
      onWord?.call(0);
      await _playAsset(path, token);
    } finally {
      await posSub?.cancel();
    }
  }

  Future<void> _speakWithKaraoke(
    String text,
    List<String> words,
    int token,
    ValueChanged<int>? onWord,
    double rate,
  ) async {
    // Kelimelerin metindeki başlangıç konumları.
    final starts = <int>[];
    var cursor = 0;
    for (final w in words) {
      final i = text.indexOf(w, cursor);
      starts.add(i < 0 ? cursor : i);
      cursor = (i < 0 ? cursor : i) + w.length;
    }

    var gotProgress = false;
    var last = -1;
    _ttsProgress = (start, end) {
      if (!_alive(token)) return;
      gotProgress = true;
      var idx = 0;
      for (var i = 0; i < starts.length; i++) {
        if (start >= starts[i]) idx = i;
      }
      if (idx != last) {
        last = idx;
        onWord?.call(idx);
      }
    };

    // Bazı cihazlar kelime ilerlemesi bildirmez: tahmini zamanlayıcıyla yedekle.
    onWord?.call(0);
    final timeline = wordTimeline(words);
    final estimatedMs = (words.join(' ').runes.length * 110 / rate).round();
    final sw = Stopwatch()..start();
    final timer = Timer.periodic(const Duration(milliseconds: 120), (t) {
      if (!_alive(token) || gotProgress) {
        t.cancel();
        return;
      }
      final idx = wordIndexAt(
        timeline,
        (sw.elapsedMilliseconds / estimatedMs).clamp(0.0, 1.0),
      );
      if (idx != last) {
        last = idx;
        onWord?.call(idx);
      }
    });

    try {
      final tts = _tts!;
      await _ttsSetup(tts, 'ar-SA', 0.38 * rate);
      if (_alive(token)) {
        _ttsBusy = true;
        await tts.speak(text);
        if (_alive(token)) _ttsBusy = false;
      }
    } catch (e) {
      debugPrint('TTS ayet okuyamadı: $e');
    } finally {
      timer.cancel();
      if (_alive(token)) _ttsProgress = null;
    }
  }

  Future<void> _runEstimatedKaraoke(
    List<String> words,
    int token,
    ValueChanged<int>? onWord, {
    required int perWordMs,
  }) async {
    for (var i = 0; i < words.length; i++) {
      if (!_alive(token)) return;
      onWord?.call(i);
      await Future<void>.delayed(Duration(milliseconds: perWordMs));
    }
  }
}
