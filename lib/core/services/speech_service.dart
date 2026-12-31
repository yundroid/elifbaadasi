import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Telefonun konuşma tanıma servisini Arapça dinlemek için ince sarmalayıcı.
///
/// Android'de Google'ın, iOS'ta Apple'ın tanıma servisi kullanılır. Arapça
/// dil paketi indirilmişse internetsiz de çalışabilir; yoksa internet
/// gerekir.
class SpeechService {
  SpeechService._();
  static final instance = SpeechService._();

  final _stt = SpeechToText();
  bool _ready = false;
  String? _localeId;

  /// Son hata (izin yok, servis yok, Arapça yok).
  String? lastError;

  /// Mikrofon iznini ister, Arapça dilini bulur. Başarısızsa [lastError]
  /// çocuğa/ebeveyne gösterilecek açıklamayı içerir.
  Future<bool> prepare() async {
    if (_ready && _localeId != null) return true;
    try {
      _ready = await _stt.initialize(
        options: [SpeechToText.androidIntentLookup],
      );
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

  /// Dinlemeye başlar. [onText] duyulan metni (ara sonuçlar dahil) bildirir,
  /// [onDone] dinleme bitince bir kez çağrılır.
  ///
  /// Telefonların tanıma servisi birkaç saniye ses duymazsa kendiliğinden
  /// kapanır. Çocuk okumaya başlamadan "duyamadım" denmesin diye, henüz
  /// hiçbir kelime duyulmadıysa dinleme [waitForSpeech] dolana kadar
  /// sessizce yeniden başlatılır. Okuma başladıktan sonra çocuk durunca
  /// (ya da durdur düğmesine basınca) biter.
  Future<void> listen({
    required void Function(String text, bool isFinal) onText,
    required VoidCallback onDone,
    Duration waitForSpeech = const Duration(seconds: 30),
  }) async {
    lastError = null;
    final session = ++_session;
    _userStopped = false;
    final deadline = DateTime.now().add(waitForSpeech);
    var heard = '';
    var finished = false;

    void done() {
      if (finished || session != _session) return;
      finished = true;
      onDone();
    }

    Future<void> start() async {
      if (session != _session || finished) return;
      var sawListening = false;
      var restarting = false;

      Future<void> ended() async {
        if (restarting || finished || session != _session) return;
        if (_userStopped || heard.trim().isNotEmpty) {
          done();
          return;
        }
        if (DateTime.now().isBefore(deadline)) {
          restarting = true;
          await Future<void>.delayed(const Duration(milliseconds: 250));
          await start();
        } else {
          done();
        }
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
      _stt.errorListener = (e) {
        if (session != _session) return;
        // "Ses yok / eşleşme yok" hataları: henüz konuşulmadıysa yeniden dinle.
        sawListening = true;
        ended();
      };
      try {
        await _stt.listen(
          onResult: (SpeechRecognitionResult r) {
            if (session != _session || finished) return;
            final words = r.recognizedWords.trim();
            if (words.isNotEmpty) heard = words;
            onText(heard, r.finalResult);
            if (r.finalResult && heard.isNotEmpty) done();
          },
          listenOptions: SpeechListenOptions(
            localeId: _localeId,
            listenMode: ListenMode.dictation,
            partialResults: true,
            cancelOnError: false,
            pauseFor: const Duration(seconds: 5),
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

  /// Çocuk durdur düğmesine bastı: duyulanla bitir.
  Future<void> stop() async {
    _userStopped = true;
    if (!_ready || !_stt.isListening) return;
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
