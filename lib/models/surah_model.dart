/// Namaz suresi veya duası.
class SurahModel {
  const SurahModel({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.summary,
    required this.ayahs,
    this.isDua = false,
  });

  /// Ses dosyaları: `assets/audio/surahs/<id>_<ayetNo>.mp3`
  final String id;
  final String title;
  final String arabicTitle;

  /// Çocuklara uygun kısa meal özeti.
  final String summary;
  final List<AyahModel> ayahs;
  final bool isDua;
}

/// Tek bir ayet ya da dua cümlesi.
class AyahModel {
  const AyahModel({
    required this.number,
    required this.arabic,
    required this.transliteration,
    required this.meaning,
  });

  final int number;
  final String arabic;
  final String transliteration;
  final String meaning;

  /// Karaoke vurgusu için kelimeler (boşluğa göre).
  List<String> get words =>
      arabic.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
}
