import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Telefonun konuşma tanıma servisini Arapça dinlemek için ince sarmalayıcı.
///
/// Android'de telefonun varsayılan (genellikle Google) tanıma servisi, iOS'ta
/// Apple'ın servisi kullanılır. Arapça dil paketi indirilmişse internetsiz de
/// çalışabilir; yoksa internet gerekir.
class SpeechService {
  SpeechService._();
  static final instance = SpeechService._();

  final _stt = SpeechToText();
  bool _ready = false;
  String? _localeId;

  /// Son hata (izin yok, servis yok, Arapça yok, internet yok).
  String? lastError;

  /// Bu dinlemede mikrofona ses geldi mi? Kelime çıkmadıysa "sesini duydum
  /// ama anlayamadım" ile "sesin hiç gelmedi" ayrımı için.
  bool heardSound = false;

  /// Mikrofon iznini ister, Arapça dilini bulur. Başarısızsa [lastError]
  /// gösterilecek açıklamayı içerir.
  Future<bool> prepare() async {
    if (_ready && _localeId != null) return true;
    try {
      // Önce telefonun varsayılan servisi. "Bulunan ilk servis" seçeneği
      // bazı telefonlarda (ör. Samsung) Arapça anlamayan bir servis seçip
      // hiçbir kelime döndürmüyordu; yalnızca varsayılan yoksa denenir.
      _ready = await _stt.initialize();
      if (!_ready) {
        _ready = await _stt.initialize(
          options: [SpeechToText.androidIntentLookup],
        );
      }
      if (!_ready) {
        lastError =
            'Mikrofon izni verilmedi ya da bu cihazda konuşma tanıma yok.';
        return false;
      }
      final locales = await _stt.locales();
      final ar = locales.where(
        (l) => l.localeId.toLowerCase().startsWith('ar'),
      );
      if (ar.isEmpty) {
        // Bazı cihazlar listeyi boş döndürür ama Arapçayı yine de tanır.
        _localeId = 'ar-SA';
      } else {
        _localeId = (ar.firstWhere(
          (l) => l.localeId.contains('SA'),
          orElse: () => ar.first,
        )).localeId;
      }
      return true;
    } catch (e) {
      debugPrint('Konuşma tanıma açılamadı: $e');
      lastError = 'Bu cihazda konuşma tanıma kullanılamıyor.';
      return false;
    }
  }

  bool get isListening => _stt.isListening;

  int _session = 0;
  bool _userStopped = false;

  /// Kullanıcıya bildirilmesi gereken, yeniden denemekle geçmeyen hatalar.
  static String? _explain(String code) => switch (code) {
    'error_permission' =>
      'Mikrofon izni yok. Telefonun ayarlarından '
          'bu uygulamaya mikrofon izni verin.',
    'error_language_not_supported' || 'error_language_unavailable' =>
      'Telefonun konuşma tanıma servisi Arapçayı tanımıyor. Google '
          'uygulamasında Ayarlar → Ses → Çevrimdışı konuşma tanıma '
          'bölümünden Arapçayı indirin.',
    'error_network' ||
    'error_network_timeout' ||
    'error_server' ||
    'error_server_disconnected' =>
      'Sesli kontrol için internet gerekiyor (ya da Google uygulamasından '
          'Arapça çevrimdışı paketini indirin).',
    _ => null,
  };

  /// Dinlemeye başlar. [onText] duyulan metnin tamamını (ara sonuçlar dahil)
  /// bildirir, [onDone] dinleme bitince bir kez çağrılır. [onLevel] 0–1
  /// arası ses seviyesidir: "sesin geliyor" göstergesi için.
  ///
  /// Telefonların tanıma servisi birkaç saniye sessizlikte kendiliğinden
  /// kapanır; uzun bir duada nefes arasında bile. Bu yüzden dinleme, duyulan
  /// parçalar birleştirilerek yeniden başlatılır. Dinleme şu durumlarda biter:
  /// kırmızı düğmeye basılınca, okuma başladıktan sonra [silenceAfterSpeech]
  /// boyunca yeni kelime gelmeyince ya da hiç konuşulmadan [waitForSpeech]
  /// dolunca.
  Future<void> listen({
    required void Function(String text, bool isFinal) onText,
    required VoidCallback onDone,
    ValueChanged<double>? onLevel,
    Duration waitForSpeech = const Duration(seconds: 30),
    Duration silenceAfterSpeech = const Duration(seconds: 6),
    Duration maxTotal = const Duration(minutes: 4),
  }) async {
    lastError = null;
    heardSound = false;
    final session = ++_session;
    _userStopped = false;
    final startedAt = DateTime.now();
    var lastWordsAt = startedAt;
    var committed = ''; // Biten parçalardan birleştirilen metin.
    var current = ''; // Sürmekte olan parçanın metni.
    var finished = false;
    var fastFailures = 0;

    String joined() =>
        [committed, current].where((s) => s.trim().isNotEmpty).join(' ').trim();

    void done() {
      if (finished || session != _session) return;
      finished = true;
      onDone();
    }

    Future<void> start() async {
      if (session != _session || finished) return;
      if (_userStopped) {
        done();
        return;
      }
      var sawListening = false;
      var segmentEnded = false;
      final segmentStart = DateTime.now();

      Future<void> ended() async {
        if (segmentEnded || finished || session != _session) return;
        segmentEnded = true;
        if (current.trim().isNotEmpty) {
          committed = joined();
          current = '';
        }
        if (_userStopped) {
          done();
          return;
        }
        final now = DateTime.now();
        final spoke = committed.isNotEmpty;
        if (now.difference(startedAt) > maxTotal ||
            (spoke && now.difference(lastWordsAt) > silenceAfterSpeech) ||
            (!spoke && now.difference(startedAt) > waitForSpeech)) {
          done();
          return;
        }
        // Servis hemen kapanıyorsa (meşgul) üst üste zorlamayalım.
        if (now.difference(segmentStart) < const Duration(seconds: 1)) {
          fastFailures++;
        } else {
          fastFailures = 0;
        }
        if (fastFailures >= 6) {
          lastError ??=
              'Mikrofon açılamadı. Başka bir uygulama mikrofonu '
              'kullanıyor olabilir.';
          done();
          return;
        }
        await Future<void>.delayed(
          Duration(milliseconds: 300 + 300 * fastFailures),
        );
        await start();
      }

      _stt.statusListener = (s) {
        if (session != _session) return;
        if (s == SpeechToText.listeningStatus) sawListening = true;
        // Başlamadan gelen eski "dinlemiyor" bildirimleri yok sayılır.
        if (sawListening &&
            (s == SpeechToText.doneStatus ||
                s == SpeechToText.notListeningStatus)) {
          ended();
        }
      };
      _stt.errorListener = (SpeechRecognitionError e) {
        if (session != _session) return;
        final why = _explain(e.errorMsg);
        if (why != null) {
          lastError = why;
          _userStopped = true;
        }
        // "Ses yok / eşleşme yok" gibi hatalar: yeniden dinlenir.
        sawListening = true;
        ended();
      };
      try {
        await _stt.listen(
          onResult: (SpeechRecognitionResult r) {
            if (session != _session || finished || segmentEnded) return;
            final words = r.recognizedWords.trim();
            if (words.isNotEmpty && words != current) {
              current = words;
              lastWordsAt = DateTime.now();
            }
            onText(joined(), false);
            if (r.finalResult) ended();
          },
          onSoundLevelChange: (level) {
            if (session != _session) return;
            // Android yaklaşık -2..10 dB, iOS 0..1 arası verir.
            final v = level > 1 ? (level / 10).clamp(0.0, 1.0) : level;
            if (v > 0.3) heardSound = true;
            onLevel?.call(v.toDouble());
          },
          listenOptions: SpeechListenOptions(
            localeId: _localeId,
            listenMode: ListenMode.dictation,
            partialResults: true,
            cancelOnError: false,
            pauseFor: const Duration(seconds: 4),
            listenFor: const Duration(seconds: 60),
          ),
        );
      } catch (e) {
        debugPrint('Dinleme başlatılamadı: $e');
        lastError = 'Dinleme başlatılamadı.';
        done();
      }
    }

    await start();
  }

  /// Durdur düğmesine basıldı: o ana kadar duyulanla bitir.
  Future<void> stop() async {
    _userStopped = true;
    if (!_ready || !_stt.isListening) return;
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
