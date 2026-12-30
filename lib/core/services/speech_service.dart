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
        onError: (e) => lastError = e.errorMsg,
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

  /// Dinlemeye başlar; [onText] her ara ve son sonuçta çağrılır.
  Future<void> listen({
    required void Function(String text, bool isFinal) onText,
    required VoidCallback onDone,
  }) async {
    lastError = null;
    void status(String s) {
      if (s == SpeechToText.doneStatus ||
          s == SpeechToText.notListeningStatus) {
        onDone();
      }
    }

    _stt.statusListener = status;
    await _stt.listen(
      onResult: (SpeechRecognitionResult r) =>
          onText(r.recognizedWords, r.finalResult),
      listenOptions: SpeechListenOptions(
        localeId: _localeId,
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: true,
        pauseFor: const Duration(seconds: 4),
        listenFor: const Duration(seconds: 40),
      ),
    );
  }

  Future<void> stop() async {
    if (!_ready || !_stt.isListening) return;
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
