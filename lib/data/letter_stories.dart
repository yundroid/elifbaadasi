import '../models/lesson_unit_model.dart';

/// Harf çizgi filmlerinde her harfin kendini tanıttığı cümleler.
///
/// Harfler birinci ağızdan konuşur; nokta sayısı ve yeri müfredattaki
/// harf bilgisiyle aynıdır (testte denetlenir).
abstract final class LetterStories {
  static const Map<String, String> _lines = {
    'elif': 'Merhaba! Ben Elif. Dümdüz bir çizgiyim, dimdik dururum. Hiç noktam yok!',
    'be': 'Selam! Ben Be. Suda yüzen bir kayık gibiyim. Altımda bir nokta var.',
    'te': 'Merhaba! Ben Te, Be’nin kardeşiyim. Üstümde iki nokta var, iki göz gibi!',
    'se': 'Selam! Ben Se. Üstümde üç nokta var, küçük bir kule gibi dizilir.',
    'cim': 'Merhaba! Ben Cim. Kocaman bir kancam var. Bir noktayı karnımın içinde saklarım.',
    'ha': 'Selam! Ben Ha. Cim’e çok benzerim ama hiç noktam yok. Sesim boğazdan gelir.',
    'hi': 'Merhaba! Ben Hı. Ha’nın kardeşiyim. Başımın üstünde bir nokta var.',
    'dal': 'Selam! Ben Dal. Eğilmiş küçük bir dal gibiyim. Hiç noktam yok.',
    'zel':
        'Merhaba! Ben Zel, Dal’ın kardeşiyim. Başımın üstünde bir nokta var.',
    'ra': 'Selam! Ben Ra. Aşağı kayan bir kaydırak gibiyim. Hiç noktam yok.',
    'ze': 'Merhaba! Ben Ze, Ra’nın kardeşiyim. Kaydırağımın tepesinde bir nokta var.',
    'sin': 'Selam! Ben Sin. Üç küçük dişim var, dalga gibi. Hiç noktam yok.',
    'sin2':
        'Merhaba! Ben Şın, Sin’in kardeşiyim. Dişlerimin üstünde üç nokta var.',
    'sad': 'Selam! Ben Sad. Başım yumurta gibi yuvarlaktır, kalın okunurum. Hiç noktam yok.',
    'dad': 'Merhaba! Ben Dad, Sad’ın kardeşiyim. Yumurtamın üstünde bir nokta var.',
    'ti': 'Selam! Ben Tı. Bayrak direği olan bir gemi gibiyim. Hiç noktam yok.',
    'zi': 'Merhaba! Ben Zı, Tı’nın kardeşiyim. Üstümde bir nokta var.',
    'ayn':
        'Selam! Ben Ayn. Ağzını açmış küçük bir balık gibiyim. Hiç noktam yok.',
    'gayn':
        'Merhaba! Ben Ğayn, Ayn’ın kardeşiyim. Başımın üstünde bir nokta var.',
    'fe': 'Selam! Ben Fe. Yuvarlak başımın üstünde bir nokta parlar.',
    'kaf': 'Merhaba! Ben Kaf. Başımın üstünde iki nokta var, gövdem derin bir çanak.',
    'kef': 'Selam! Ben Kef. İçimde küçük bir şapka taşırım. Hiç noktam yok.',
    'lam': 'Merhaba! Ben Lam. Ucu kıvrık, uzun bir oltayım. Hiç noktam yok.',
    'mim': 'Selam! Ben Mim. Kuyruklu küçük bir boncuk gibiyim. Hiç noktam yok.',
    'nun': 'Merhaba! Ben Nun. Bir çanak gibiyim, üstümde bir nokta var.',
    'vav': 'Selam! Ben Vav. Kuyruğunu sallayan bir yavru kuş gibiyim. Hiç noktam yok.',
    'he': 'Merhaba! Ben He. Yuvarlak bir simit gibiyim. Hiç noktam yok.',
    'lamelif':
        'Selam! Biz Lamelif’iz. Lam ile Elif el ele tutuştuk, hiç ayrılmayız!',
    'hemze': 'Merhaba! Ben Hemze. Küçük bir kanca gibiyim. Bazen başka harflerin üstüne otururum.',
    'ye': 'Selam! Ben Ye. Kıvrık bir kuyruğum var. Altımda iki nokta var, iki göz gibi.',
  };

  static String of(LetterModel l) =>
      _lines[l.id] ?? 'Merhaba! Ben ${l.name}. ${l.hint}';

  static bool has(String id) => _lines.containsKey(id);
}
