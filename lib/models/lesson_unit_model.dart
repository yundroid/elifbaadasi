import 'dart:ui' show Offset;

/// Harfin noktalarının bulunduğu bölge.
enum DotZone { none, above, inside, below }

extension DotZoneLabel on DotZone {
  String get label => switch (this) {
    DotZone.none => 'Noktasız',
    DotZone.above => 'Üstte',
    DotZone.inside => 'İçinde',
    DotZone.below => 'Altta',
  };
}

/// Elif-Ba harflerinden tek bir öğrenme birimi.
///
/// [strokes] harfin çizim kılavuzudur: 0..1 aralığında normalize edilmiş,
/// sağdan sola (Arapça yazım yönünde) sıralanmış kontrol noktaları.
/// [dots] nokta merkezleri yine 0..1 koordinatlarındadır.
class LetterModel {
  const LetterModel({
    required this.id,
    required this.arabic,
    required this.name,
    required this.arabicName,
    required this.sound,
    required this.hint,
    required this.strokes,
    this.dots = const [],
    this.dotZone = DotZone.none,
    this.dotlessBody,
    this.twinIds = const [],
    this.joinsNext = true,
    this.joinsPrevious = true,
  });

  /// Benzersiz anahtar (ses dosyası adı da budur: `assets/audio/letters/<id>.mp3`).
  final String id;

  /// Harfin yalın (tek başına) yazılışı.
  final String arabic;

  /// Türkçe adı: "Elif", "Be"...
  final String name;

  /// TTS için Arapça adı: "أَلِف", "بَاء"...
  final String arabicName;

  /// Çocuğa söylenecek kısa ses ipucu ("b sesi").
  final String sound;

  /// Görsel hafıza ipucu.
  final String hint;

  final List<List<Offset>> strokes;
  final List<Offset> dots;
  final DotZone dotZone;

  /// Nokta Avı için noktasız gövde (ör. Be/Te/Se için "ٮ").
  final String? dotlessBody;

  /// Aynı gövdeyi paylaşan ikiz harfler.
  final List<String> twinIds;

  /// Harf kendinden sonraki harfe bağlanır mı? (Elif, Dal, Ra, Vav... bağlanmaz)
  final bool joinsNext;

  /// Harf kendinden önceki harfe bağlanabilir mi? (Hemze bağlanmaz)
  final bool joinsPrevious;

  int get dotCount => dots.length;
  bool get hasDots => dots.isNotEmpty;

  static const String tatweel = 'ـ';

  /// Kelime içindeki konum formları.
  String get isolatedForm => arabic;
  String get initialForm => joinsNext ? '$arabic$tatweel' : arabic;
  String get medialForm =>
      '${joinsPrevious ? tatweel : ''}$arabic${joinsNext ? tatweel : ''}';
  String get finalForm => '${joinsPrevious ? tatweel : ''}$arabic';
}

/// Harekeler takımadasındaki bir kavram (Üstün, Cezm, Med...).
class HarakatConcept {
  const HarakatConcept({
    required this.id,
    required this.symbol,
    required this.name,
    required this.description,
    required this.examples,
    this.comparePairs = const [],
  });

  final String id;

  /// İşaretin kendisi, kesik daire üzerinde gösterilir (ör. "ـَ").
  final String symbol;
  final String name;
  final String description;
  final List<SyllableExample> examples;

  /// Kısa/uzun veya ayrı/bağlı karşılaştırmaları.
  final List<ComparePair> comparePairs;
}

/// Dokunulduğunda okunan hece/kelime örneği.
class SyllableExample {
  const SyllableExample({
    required this.id,
    required this.arabic,
    required this.reading,
  });

  /// Ses dosyası: `assets/audio/harakat/<id>.mp3`
  final String id;
  final String arabic;

  /// Türkçe okunuşu.
  final String reading;
}

class ComparePair {
  const ComparePair({required this.first, required this.second, this.note});
  final SyllableExample first;
  final SyllableExample second;
  final String? note;
}

/// "Dinle ve doğru heceyi seç" sorusu.
class HarakatQuiz {
  const HarakatQuiz({required this.answer, required this.options});

  final SyllableExample answer;

  /// Seçenekler (doğru cevap dahil, Arapça).
  final List<String> options;
}

class HarakatLessonData {
  const HarakatLessonData({
    required this.id,
    required this.islandId,
    required this.title,
    required this.intro,
    required this.concepts,
    required this.quiz,
  });

  final String id;
  final String islandId;
  final String title;
  final String intro;
  final List<HarakatConcept> concepts;
  final List<HarakatQuiz> quiz;
}

/// Kelimeler Adası'ndaki yapboz kelimesi.
class WordModel {
  const WordModel({
    required this.id,
    required this.arabic,
    required this.pieces,
    required this.reading,
    required this.meaning,
    this.source,
  });

  /// Ses dosyası: `assets/audio/words/<id>.mp3`
  final String id;

  /// Tam (harekeli) kelime.
  final String arabic;

  /// Sağdan sola harf parçaları (harekeleriyle): ['كَ', 'تَ', 'بَ'].
  final List<String> pieces;
  final String reading;
  final String meaning;

  /// Kur'an'da geçtiği yer (çocuklara gösterilecek kısa bilgi).
  final String? source;

  int get letterCount => pieces.length;
}
