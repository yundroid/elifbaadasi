import 'dart:ui' show Color, Offset;

import '../models/island_model.dart';
import '../models/lesson_unit_model.dart';
import '../models/surah_model.dart';

/// Uygulamanın tüm müfredatı: tip güvenli, statik ve çevrimdışı.
///
/// Çizim yolları 0..1 kutusunda, sağdan sola sıralanmış kontrol noktalarıdır.
/// Gerçek fonta birebir uymaları gerekmez; çocuğun parmağını doğru yönde
/// ve doğru biçimde gezdirmesi için sadeleştirilmiş iskeletlerdir.
class CurriculumRepository {
  CurriculumRepository._();

  // ---------------------------------------------------------------------------
  // Ortak gövde iskeletleri
  // ---------------------------------------------------------------------------

  static const List<Offset> _beBody = [
    Offset(0.86, 0.40),
    Offset(0.84, 0.58),
    Offset(0.70, 0.66),
    Offset(0.50, 0.67),
    Offset(0.30, 0.66),
    Offset(0.16, 0.58),
    Offset(0.14, 0.42),
  ];

  static const List<Offset> _cimBody = [
    Offset(0.26, 0.28),
    Offset(0.48, 0.22),
    Offset(0.70, 0.26),
    Offset(0.52, 0.36),
    Offset(0.34, 0.48),
    Offset(0.24, 0.64),
    Offset(0.32, 0.80),
    Offset(0.52, 0.86),
    Offset(0.74, 0.80),
  ];

  static const List<Offset> _dalBody = [
    Offset(0.42, 0.24),
    Offset(0.54, 0.40),
    Offset(0.64, 0.56),
    Offset(0.62, 0.68),
    Offset(0.46, 0.70),
    Offset(0.30, 0.68),
  ];

  static const List<Offset> _raBody = [
    Offset(0.62, 0.36),
    Offset(0.64, 0.52),
    Offset(0.56, 0.68),
    Offset(0.42, 0.80),
    Offset(0.26, 0.86),
  ];

  static const List<Offset> _sinBody = [
    Offset(0.92, 0.36),
    Offset(0.90, 0.52),
    Offset(0.82, 0.54),
    Offset(0.78, 0.40),
    Offset(0.74, 0.54),
    Offset(0.66, 0.54),
    Offset(0.62, 0.40),
    Offset(0.58, 0.56),
    Offset(0.50, 0.70),
    Offset(0.34, 0.76),
    Offset(0.18, 0.68),
    Offset(0.12, 0.50),
  ];

  static const List<Offset> _sadBody = [
    Offset(0.60, 0.54),
    Offset(0.70, 0.40),
    Offset(0.86, 0.36),
    Offset(0.94, 0.46),
    Offset(0.84, 0.56),
    Offset(0.62, 0.56),
    Offset(0.54, 0.62),
    Offset(0.46, 0.72),
    Offset(0.30, 0.78),
    Offset(0.16, 0.70),
    Offset(0.12, 0.52),
  ];

  static const List<Offset> _tiLoop = [
    Offset(0.36, 0.62),
    Offset(0.50, 0.46),
    Offset(0.70, 0.42),
    Offset(0.82, 0.52),
    Offset(0.72, 0.62),
    Offset(0.50, 0.64),
    Offset(0.26, 0.64),
  ];

  static const List<Offset> _tiStem = [
    Offset(0.38, 0.14),
    Offset(0.38, 0.38),
    Offset(0.38, 0.60),
  ];

  static const List<Offset> _aynBody = [
    Offset(0.64, 0.26),
    Offset(0.50, 0.20),
    Offset(0.40, 0.30),
    Offset(0.50, 0.42),
    Offset(0.68, 0.44),
    Offset(0.46, 0.52),
    Offset(0.32, 0.66),
    Offset(0.38, 0.84),
    Offset(0.58, 0.90),
    Offset(0.76, 0.84),
  ];

  static const List<Offset> _feBody = [
    Offset(0.80, 0.50),
    Offset(0.70, 0.44),
    Offset(0.72, 0.32),
    Offset(0.84, 0.32),
    Offset(0.88, 0.46),
    Offset(0.78, 0.58),
    Offset(0.56, 0.62),
    Offset(0.32, 0.62),
    Offset(0.16, 0.56),
    Offset(0.12, 0.42),
  ];

  static const List<Offset> _kafBody = [
    Offset(0.70, 0.46),
    Offset(0.60, 0.38),
    Offset(0.64, 0.26),
    Offset(0.76, 0.28),
    Offset(0.80, 0.44),
    Offset(0.72, 0.66),
    Offset(0.52, 0.80),
    Offset(0.32, 0.78),
    Offset(0.20, 0.64),
    Offset(0.20, 0.50),
  ];

  static const List<Offset> _nunBody = [
    Offset(0.80, 0.42),
    Offset(0.78, 0.62),
    Offset(0.62, 0.76),
    Offset(0.42, 0.76),
    Offset(0.26, 0.64),
    Offset(0.22, 0.46),
  ];

  static const List<Offset> _yeBody = [
    Offset(0.64, 0.28),
    Offset(0.50, 0.24),
    Offset(0.46, 0.36),
    Offset(0.62, 0.46),
    Offset(0.72, 0.58),
    Offset(0.56, 0.70),
    Offset(0.34, 0.72),
    Offset(0.18, 0.64),
    Offset(0.14, 0.50),
  ];

  // ---------------------------------------------------------------------------
  // 30 Harf
  // ---------------------------------------------------------------------------

  static const List<LetterModel> letters = [
    // Ada 1 – Başlangıç Kumsalı
    LetterModel(
      id: 'elif',
      arabic: 'ا',
      name: 'Elif',
      arabicName: 'أَلِفْ',
      sound: 'a sesi',
      hint: 'Elif dimdik duran bir direk gibidir.',
      strokes: [
        [Offset(0.5, 0.12), Offset(0.5, 0.5), Offset(0.5, 0.88)],
      ],
      joinsNext: false,
    ),
    LetterModel(
      id: 'be',
      arabic: 'ب',
      name: 'Be',
      arabicName: 'بَاءْ',
      sound: 'b sesi',
      hint: 'Be bir kayıktır; tek noktası altında yüzer.',
      strokes: [_beBody],
      dots: [Offset(0.5, 0.84)],
      dotZone: DotZone.below,
      dotlessBody: 'ٮ',
      twinIds: ['te', 'se'],
    ),
    LetterModel(
      id: 'te',
      arabic: 'ت',
      name: 'Te',
      arabicName: 'تَاءْ',
      sound: 't sesi',
      hint: 'Te kayığının üstünde iki nokta oturur.',
      strokes: [_beBody],
      dots: [Offset(0.42, 0.44), Offset(0.58, 0.44)],
      dotZone: DotZone.above,
      dotlessBody: 'ٮ',
      twinIds: ['be', 'se'],
    ),
    LetterModel(
      id: 'se',
      arabic: 'ث',
      name: 'Se',
      arabicName: 'ثَاءْ',
      sound: 'peltek s sesi',
      hint: 'Se kayığının üstünde üç nokta bir kule yapar.',
      strokes: [_beBody],
      dots: [Offset(0.42, 0.46), Offset(0.58, 0.46), Offset(0.5, 0.32)],
      dotZone: DotZone.above,
      dotlessBody: 'ٮ',
      twinIds: ['be', 'te'],
    ),
    LetterModel(
      id: 'cim',
      arabic: 'ج',
      name: 'Cim',
      arabicName: 'جِيمْ',
      sound: 'c sesi',
      hint: 'Cim’in noktası karnının içinde saklanır.',
      strokes: [_cimBody],
      dots: [Offset(0.52, 0.64)],
      dotZone: DotZone.inside,
      dotlessBody: 'ح',
      twinIds: ['ha', 'hi'],
    ),

    // Ada 2 – Nokta Mağarası
    LetterModel(
      id: 'ha',
      arabic: 'ح',
      name: 'Ha',
      arabicName: 'حَاءْ',
      sound: 'boğazdan h sesi',
      hint: 'Ha, Cim’in noktasız kardeşidir.',
      strokes: [_cimBody],
      dotlessBody: 'ح',
      twinIds: ['cim', 'hi'],
    ),
    LetterModel(
      id: 'hi',
      arabic: 'خ',
      name: 'Hı',
      arabicName: 'خَاءْ',
      sound: 'hırıltılı h sesi',
      hint: 'Hı’nın noktası başının üstündedir.',
      strokes: [_cimBody],
      dots: [Offset(0.48, 0.10)],
      dotZone: DotZone.above,
      dotlessBody: 'ح',
      twinIds: ['cim', 'ha'],
    ),
    LetterModel(
      id: 'dal',
      arabic: 'د',
      name: 'Dal',
      arabicName: 'دَالْ',
      sound: 'd sesi',
      hint: 'Dal, eğilmiş bir dal gibidir.',
      strokes: [_dalBody],
      dotlessBody: 'د',
      twinIds: ['zel'],
      joinsNext: false,
    ),
    LetterModel(
      id: 'zel',
      arabic: 'ذ',
      name: 'Zel',
      arabicName: 'ذَالْ',
      sound: 'peltek z sesi',
      hint: 'Zel, Dal’ın başına bir nokta takar.',
      strokes: [_dalBody],
      dots: [Offset(0.44, 0.10)],
      dotZone: DotZone.above,
      dotlessBody: 'د',
      twinIds: ['dal'],
      joinsNext: false,
    ),
    LetterModel(
      id: 'ra',
      arabic: 'ر',
      name: 'Ra',
      arabicName: 'رَاءْ',
      sound: 'r sesi',
      hint: 'Ra, aşağı kayan bir kaydırak gibidir.',
      strokes: [_raBody],
      dotlessBody: 'ر',
      twinIds: ['ze'],
      joinsNext: false,
    ),

    // Ada 3 – Dalga Koyu
    LetterModel(
      id: 'ze',
      arabic: 'ز',
      name: 'Ze',
      arabicName: 'زَايْ',
      sound: 'z sesi',
      hint: 'Ze, kaydırağın tepesine bir nokta koyar.',
      strokes: [_raBody],
      dots: [Offset(0.62, 0.20)],
      dotZone: DotZone.above,
      dotlessBody: 'ر',
      twinIds: ['ra'],
      joinsNext: false,
    ),
    LetterModel(
      id: 'sin',
      arabic: 'س',
      name: 'Sin',
      arabicName: 'سِينْ',
      sound: 's sesi',
      hint: 'Sin’in üç küçük dişi vardır, dalga gibi.',
      strokes: [_sinBody],
      dotlessBody: 'س',
      twinIds: ['sin2'],
    ),
    LetterModel(
      id: 'sin2',
      arabic: 'ش',
      name: 'Şın',
      arabicName: 'شِينْ',
      sound: 'ş sesi',
      hint: 'Şın, dişlerinin üstüne üç nokta dizer.',
      strokes: [_sinBody],
      dots: [Offset(0.70, 0.30), Offset(0.84, 0.30), Offset(0.77, 0.18)],
      dotZone: DotZone.above,
      dotlessBody: 'س',
      twinIds: ['sin'],
    ),
    LetterModel(
      id: 'sad',
      arabic: 'ص',
      name: 'Sad',
      arabicName: 'صَادْ',
      sound: 'kalın s sesi',
      hint: 'Sad’ın başı bir yumurta gibi yuvarlaktır.',
      strokes: [_sadBody],
      dotlessBody: 'ص',
      twinIds: ['dad'],
    ),
    LetterModel(
      id: 'dad',
      arabic: 'ض',
      name: 'Dad',
      arabicName: 'ضَادْ',
      sound: 'kalın d sesi',
      hint: 'Dad, Sad’ın yumurtasına bir nokta koyar.',
      strokes: [_sadBody],
      dots: [Offset(0.78, 0.22)],
      dotZone: DotZone.above,
      dotlessBody: 'ص',
      twinIds: ['sad'],
    ),

    // Ada 4 – Rüzgar Tepesi
    LetterModel(
      id: 'ti',
      arabic: 'ط',
      name: 'Tı',
      arabicName: 'طَاءْ',
      sound: 'kalın t sesi',
      hint: 'Tı, bayrak direği olan bir gemidir.',
      strokes: [_tiLoop, _tiStem],
      dotlessBody: 'ط',
      twinIds: ['zi'],
    ),
    LetterModel(
      id: 'zi',
      arabic: 'ظ',
      name: 'Zı',
      arabicName: 'ظَاءْ',
      sound: 'kalın peltek z sesi',
      hint: 'Zı, geminin yanına bir nokta ekler.',
      strokes: [_tiLoop, _tiStem],
      dots: [Offset(0.60, 0.30)],
      dotZone: DotZone.above,
      dotlessBody: 'ط',
      twinIds: ['ti'],
    ),
    LetterModel(
      id: 'ayn',
      arabic: 'ع',
      name: 'Ayn',
      arabicName: 'عَيْنْ',
      sound: 'boğazdan a sesi',
      hint: 'Ayn, ağzını açmış küçük bir balık gibidir.',
      strokes: [_aynBody],
      dotlessBody: 'ع',
      twinIds: ['gayn'],
    ),
    LetterModel(
      id: 'gayn',
      arabic: 'غ',
      name: 'Ğayn',
      arabicName: 'غَيْنْ',
      sound: 'ğ sesi',
      hint: 'Ğayn, balığın başına bir nokta koyar.',
      strokes: [_aynBody],
      dots: [Offset(0.52, 0.08)],
      dotZone: DotZone.above,
      dotlessBody: 'ع',
      twinIds: ['ayn'],
    ),
    LetterModel(
      id: 'fe',
      arabic: 'ف',
      name: 'Fe',
      arabicName: 'فَاءْ',
      sound: 'f sesi',
      hint: 'Fe’nin yuvarlak başında bir nokta parlar.',
      strokes: [_feBody],
      dots: [Offset(0.80, 0.16)],
      dotZone: DotZone.above,
      dotlessBody: 'ڡ',
      twinIds: ['kaf'],
    ),

    // Ada 5 – Hazine Ormanı
    LetterModel(
      id: 'kaf',
      arabic: 'ق',
      name: 'Kaf',
      arabicName: 'قَافْ',
      sound: 'kalın k sesi',
      hint: 'Kaf’ın başında iki nokta, gövdesi derin bir çanak.',
      strokes: [_kafBody],
      dots: [Offset(0.62, 0.12), Offset(0.76, 0.12)],
      dotZone: DotZone.above,
      dotlessBody: 'ٯ',
      twinIds: ['fe'],
    ),
    LetterModel(
      id: 'kef',
      arabic: 'ك',
      name: 'Kef',
      arabicName: 'كَافْ',
      sound: 'ince k sesi',
      hint: 'Kef, içinde küçük bir şapka taşır.',
      strokes: [
        [
          Offset(0.80, 0.14),
          Offset(0.80, 0.44),
          Offset(0.78, 0.66),
          Offset(0.56, 0.68),
          Offset(0.32, 0.68),
          Offset(0.18, 0.56),
        ],
        [Offset(0.58, 0.34), Offset(0.46, 0.42), Offset(0.58, 0.50)],
      ],
    ),
    LetterModel(
      id: 'lam',
      arabic: 'ل',
      name: 'Lam',
      arabicName: 'لَامْ',
      sound: 'l sesi',
      hint: 'Lam, ucu kıvrık uzun bir oltadır.',
      strokes: [
        [
          Offset(0.70, 0.12),
          Offset(0.70, 0.40),
          Offset(0.68, 0.64),
          Offset(0.54, 0.80),
          Offset(0.36, 0.80),
          Offset(0.26, 0.64),
        ],
      ],
    ),
    LetterModel(
      id: 'mim',
      arabic: 'م',
      name: 'Mim',
      arabicName: 'مِيمْ',
      sound: 'm sesi',
      hint: 'Mim, kuyruklu küçük bir boncuktur.',
      strokes: [
        [
          Offset(0.56, 0.46),
          Offset(0.64, 0.34),
          Offset(0.78, 0.40),
          Offset(0.72, 0.54),
          Offset(0.56, 0.52),
          Offset(0.46, 0.62),
          Offset(0.44, 0.88),
        ],
      ],
    ),
    LetterModel(
      id: 'nun',
      arabic: 'ن',
      name: 'Nun',
      arabicName: 'نُونْ',
      sound: 'n sesi',
      hint: 'Nun bir çanaktır; tek noktası içine düşmüştür.',
      strokes: [_nunBody],
      dots: [Offset(0.50, 0.42)],
      dotZone: DotZone.above,
      dotlessBody: 'ں',
      twinIds: ['be'],
    ),

    // Ada 6 – Zirve Limanı
    LetterModel(
      id: 'vav',
      arabic: 'و',
      name: 'Vav',
      arabicName: 'وَاوْ',
      sound: 'v sesi',
      hint: 'Vav, kuyruğunu sallayan bir yavru kuştur.',
      strokes: [
        [
          Offset(0.60, 0.50),
          Offset(0.50, 0.40),
          Offset(0.40, 0.48),
          Offset(0.52, 0.58),
          Offset(0.64, 0.52),
          Offset(0.62, 0.68),
          Offset(0.50, 0.82),
          Offset(0.30, 0.88),
        ],
      ],
      joinsNext: false,
    ),
    LetterModel(
      id: 'he',
      arabic: 'ه',
      name: 'He',
      arabicName: 'هَاءْ',
      sound: 'h sesi',
      hint: 'He, yuvarlak bir simit gibidir.',
      strokes: [
        [
          Offset(0.52, 0.28),
          Offset(0.32, 0.42),
          Offset(0.34, 0.66),
          Offset(0.54, 0.74),
          Offset(0.70, 0.60),
          Offset(0.66, 0.38),
          Offset(0.52, 0.28),
        ],
      ],
    ),
    LetterModel(
      id: 'lamelif',
      arabic: 'لا',
      name: 'Lamelif',
      arabicName: 'لَامْ أَلِفْ',
      sound: 'la sesi',
      hint: 'Lamelif’te Lam ile Elif el ele tutuşur.',
      strokes: [
        [
          Offset(0.70, 0.14),
          Offset(0.62, 0.48),
          Offset(0.50, 0.74),
          Offset(0.34, 0.80),
          Offset(0.26, 0.66),
        ],
        [Offset(0.30, 0.14), Offset(0.40, 0.46), Offset(0.50, 0.74)],
      ],
      joinsNext: false,
    ),
    LetterModel(
      id: 'hemze',
      arabic: 'ء',
      name: 'Hemze',
      arabicName: 'هَمْزَةْ',
      sound: 'kesik a sesi',
      hint: 'Hemze, küçük bir kanca gibidir.',
      strokes: [
        [
          Offset(0.62, 0.34),
          Offset(0.48, 0.28),
          Offset(0.42, 0.40),
          Offset(0.54, 0.50),
          Offset(0.66, 0.50),
          Offset(0.40, 0.64),
        ],
      ],
      joinsNext: false,
      joinsPrevious: false,
    ),
    LetterModel(
      id: 'ye',
      arabic: 'ي',
      name: 'Ye',
      arabicName: 'يَاءْ',
      sound: 'y sesi',
      hint: 'Ye’nin altında iki nokta, iki göz gibi bakar.',
      strokes: [_yeBody],
      dots: [Offset(0.42, 0.86), Offset(0.58, 0.86)],
      dotZone: DotZone.below,
      dotlessBody: 'ى',
      twinIds: ['be', 'te'],
    ),
  ];

  static final Map<String, LetterModel> _letterById = {
    for (final l in letters) l.id: l,
  };

  static LetterModel letter(String id) => _letterById[id]!;
  static LetterModel? tryLetter(String id) => _letterById[id];

  // ---------------------------------------------------------------------------
  // Adalar
  // ---------------------------------------------------------------------------

  static const List<IslandModel> islands = [
    IslandModel(
      id: 'island_1',
      index: 0,
      title: 'Başlangıç Kumsalı',
      emoji: '🏖️',
      section: IslandSection.letters,
      color: Color(0xFF34D399),
      unitIds: ['elif', 'be', 'te', 'se', 'cim'],
    ),
    IslandModel(
      id: 'island_2',
      index: 1,
      title: 'Nokta Mağarası',
      emoji: '🕳️',
      section: IslandSection.letters,
      color: Color(0xFF10B981),
      unitIds: ['ha', 'hi', 'dal', 'zel', 'ra'],
    ),
    IslandModel(
      id: 'island_3',
      index: 2,
      title: 'Dalga Koyu',
      emoji: '🌊',
      section: IslandSection.letters,
      color: Color(0xFF22C55E),
      unitIds: ['ze', 'sin', 'sin2', 'sad', 'dad'],
    ),
    IslandModel(
      id: 'island_4',
      index: 3,
      title: 'Rüzgar Tepesi',
      emoji: '🪁',
      section: IslandSection.letters,
      color: Color(0xFF84CC16),
      unitIds: ['ti', 'zi', 'ayn', 'gayn', 'fe'],
    ),
    IslandModel(
      id: 'island_5',
      index: 4,
      title: 'Hazine Ormanı',
      emoji: '🌴',
      section: IslandSection.letters,
      color: Color(0xFF16A34A),
      unitIds: ['kaf', 'kef', 'lam', 'mim', 'nun'],
    ),
    IslandModel(
      id: 'island_6',
      index: 5,
      title: 'Zirve Limanı',
      emoji: '⛵',
      section: IslandSection.letters,
      color: Color(0xFF0D9488),
      unitIds: ['vav', 'he', 'lamelif', 'hemze', 'ye'],
    ),
    IslandModel(
      id: 'island_7',
      index: 6,
      title: 'Üstün · Esre · Ötre',
      emoji: '🎵',
      section: IslandSection.harakat,
      color: Color(0xFFF472B6),
      unitIds: ['harakat_7'],
    ),
    IslandModel(
      id: 'island_13',
      index: 7,
      title: 'Tenvin Adası',
      emoji: '✨',
      section: IslandSection.harakat,
      color: Color(0xFFFB923C),
      unitIds: ['harakat_tenvin'],
    ),
    IslandModel(
      id: 'island_8',
      index: 8,
      title: 'Cezm ve Şedde',
      emoji: '🔗',
      section: IslandSection.harakat,
      color: Color(0xFFA78BFA),
      unitIds: ['harakat_8'],
    ),
    IslandModel(
      id: 'island_9',
      index: 9,
      title: 'Med Harfleri',
      emoji: '〰️',
      section: IslandSection.harakat,
      color: Color(0xFF818CF8),
      unitIds: ['harakat_9'],
    ),
    IslandModel(
      id: 'island_10',
      index: 10,
      title: 'Kelimeler Adası',
      emoji: '🧩',
      section: IslandSection.words,
      color: Color(0xFF15803D),
      unitIds: [
        'word_kul',
        'word_men',
        'word_lem',
        'word_huve',
        'word_ketebe',
        'word_halaka',
        'word_ceale',
        'word_ehad',
        'word_hasede',
        'word_kevser',
        'word_ebter',
        'word_vesvese',
      ],
    ),
    IslandModel(
      id: 'island_11',
      index: 11,
      title: 'Deniz Feneri',
      emoji: '🗼',
      section: IslandSection.surahs,
      color: Color(0xFFF59E0B),
      unitIds: [
        'subhaneke',
        'euzu',
        'fatiha',
        'fil',
        'kureys',
        'maun',
        'kevser',
        'kafirun',
        'nasr',
        'tebbet',
        'ihlas',
        'felak',
        'nas',
        'tesbihat',
        'ettehiyyatu',
        'salli',
        'barik',
        'rabbena',
        'kunut1',
        'kunut2',
      ],
    ),
    IslandModel(
      id: 'island_12',
      index: 12,
      title: 'Eğlence Adası',
      emoji: '🎡',
      section: IslandSection.funfair,
      color: Color(0xFFFB7185),
    ),
  ];

  static IslandModel island(String id) => islands.firstWhere((i) => i.id == id);

  /// Haritanın tepesinde sisler içinde bekleyen, yakında gelecek adalar.
  /// Ne olacakları henüz belli değil; bu yüzden adları yok.
  static const List<ComingSoonIsland> comingSoon = [
    ComingSoonIsland(id: 'soon_1', color: Color(0xFF34D399)),
    ComingSoonIsland(id: 'soon_2', color: Color(0xFF818CF8)),
    ComingSoonIsland(id: 'soon_3', color: Color(0xFFF59E0B)),
    ComingSoonIsland(id: 'soon_4', color: Color(0xFF38BDF8)),
  ];

  /// Harf adasının harfleri; diğer adalar için boş liste.
  static List<LetterModel> lettersOf(IslandModel island) =>
      island.section == IslandSection.letters
      ? island.unitIds.map(letter).toList()
      : const [];

  /// Bir harfin hangi adada olduğu.
  static IslandModel islandOfLetter(String letterId) => islands.firstWhere(
    (i) => i.section == IslandSection.letters && i.unitIds.contains(letterId),
  );

  /// Şimdiye kadar öğrenilmiş (bu ada dahil) tüm harfler — çeldirici seçmek için.
  static List<LetterModel> lettersUpTo(IslandModel island) => islands
      .where(
        (i) => i.section == IslandSection.letters && i.index <= island.index,
      )
      .expand(lettersOf)
      .toList();

  // ---------------------------------------------------------------------------
  // Mini oyunlar
  // ---------------------------------------------------------------------------

  static const String gameBalloons = 'balloons';
  static const String gameDots = 'dots';
  static const String gameMemory = 'memory';

  /// Harf adalarının oyunları. Diğer adalar için bkz. `GamePools.gamesFor`.
  static const String gameFish = 'fish';
  static const List<String> miniGames = [
    gameBalloons,
    'race',
    'match',
    gameDots,
    gameFish,
    gameMemory,
  ];

  /// Nokta Avı'nda sorulacak noktalı harfler (adanın kendi harfleri +
  /// gövdesini paylaşan ikizleri).
  static List<LetterModel> dotHunterPool(IslandModel island) {
    final ids = <String>{};
    for (final l in lettersOf(island)) {
      if (l.dotlessBody == null) continue;
      ids.add(l.id);
      ids.addAll(l.twinIds);
    }
    final pool = ids.map(letter).where((l) => l.dotlessBody != null).toList();
    return pool;
  }

  // ---------------------------------------------------------------------------
  // Harekeler Takımadası
  // ---------------------------------------------------------------------------

  static const _be = SyllableExample(id: 'be_e', arabic: 'بَ', reading: 'Be');
  static const _bi = SyllableExample(id: 'be_i', arabic: 'بِ', reading: 'Bi');
  static const _bu = SyllableExample(id: 'be_u', arabic: 'بُ', reading: 'Bu');
  static const _ben = SyllableExample(
    id: 'be_en',
    arabic: 'بً',
    reading: 'Ben',
  );
  static const _bin = SyllableExample(
    id: 'be_in',
    arabic: 'بٍ',
    reading: 'Bin',
  );
  static const _bun = SyllableExample(
    id: 'be_un',
    arabic: 'بٌ',
    reading: 'Bun',
  );

  static const List<HarakatLessonData> harakatLessons = [
    HarakatLessonData(
      id: 'harakat_7',
      islandId: 'island_7',
      title: 'Üstün, Esre, Ötre',
      intro: 'Harekeler harflere ses veren küçük işaretlerdir. Harfler onlar olmadan konuşamaz!',
      concepts: [
        HarakatConcept(
          id: 'ustun',
          symbol: 'ـَ',
          name: 'Üstün',
          description: 'Harfin üstüne eğik bir çizgi. Harfi "e" ya da "a" sesiyle okuturuz.',
          examples: [
            _be,
            SyllableExample(id: 'te_e', arabic: 'تَ', reading: 'Te'),
            SyllableExample(id: 'me_e', arabic: 'مَ', reading: 'Me'),
            SyllableExample(id: 'ne_e', arabic: 'نَ', reading: 'Ne'),
            SyllableExample(id: 'ke_e', arabic: 'كَ', reading: 'Ke'),
            SyllableExample(id: 'sa_a', arabic: 'صَ', reading: 'Sa'),
          ],
        ),
        HarakatConcept(
          id: 'esre',
          symbol: 'ـِ',
          name: 'Esre',
          description: 'Harfin altına eğik bir çizgi. Harfi "i" ya da "ı" sesiyle okuturuz.',
          examples: [
            _bi,
            SyllableExample(id: 'te_i', arabic: 'تِ', reading: 'Ti'),
            SyllableExample(id: 'me_i', arabic: 'مِ', reading: 'Mi'),
            SyllableExample(id: 'ne_i', arabic: 'نِ', reading: 'Ni'),
            SyllableExample(id: 'ke_i', arabic: 'كِ', reading: 'Ki'),
            SyllableExample(id: 'sa_i', arabic: 'صِ', reading: 'Sı'),
          ],
        ),
        HarakatConcept(
          id: 'otre',
          symbol: 'ـُ',
          name: 'Ötre',
          description: 'Harfin üstüne küçük bir vav. Harfi "u" ya da "ü" sesiyle okuturuz.',
          examples: [
            _bu,
            SyllableExample(id: 'te_u', arabic: 'تُ', reading: 'Tu'),
            SyllableExample(id: 'me_u', arabic: 'مُ', reading: 'Mu'),
            SyllableExample(id: 'ne_u', arabic: 'نُ', reading: 'Nu'),
            SyllableExample(id: 'ke_u', arabic: 'كُ', reading: 'Ku'),
            SyllableExample(id: 'sa_u', arabic: 'صُ', reading: 'Su'),
          ],
        ),
      ],
      quiz: [
        HarakatQuiz(answer: _be, options: ['بَ', 'بِ', 'بُ']),
        HarakatQuiz(
          answer: SyllableExample(id: 'me_i', arabic: 'مِ', reading: 'Mi'),
          options: ['مُ', 'مِ', 'مَ'],
        ),
        HarakatQuiz(
          answer: SyllableExample(id: 'ne_u', arabic: 'نُ', reading: 'Nu'),
          options: ['نَ', 'نِ', 'نُ'],
        ),
        HarakatQuiz(
          answer: SyllableExample(id: 'ke_e', arabic: 'كَ', reading: 'Ke'),
          options: ['كِ', 'كَ', 'كُ'],
        ),
        HarakatQuiz(
          answer: SyllableExample(id: 'te_i', arabic: 'تِ', reading: 'Ti'),
          options: ['تُ', 'تَ', 'تِ'],
        ),
      ],
    ),
    HarakatLessonData(
      id: 'harakat_tenvin',
      islandId: 'island_13',
      title: 'Tenvin',
      intro: 'Bazen harekeler ikiz olur! İki üstün, iki esre ya da iki ötre. Bunlara tenvin denir; sonuna "n" sesi ekleriz.',
      concepts: [
        HarakatConcept(
          id: 'tenvin_ustun',
          symbol: 'ـً',
          name: 'İki Üstün',
          description: 'Harfin üstünde iki üstün varsa "en" diye okuruz.',
          examples: [
            _ben,
            SyllableExample(id: 'te_en', arabic: 'تً', reading: 'Ten'),
            SyllableExample(id: 'me_en', arabic: 'مً', reading: 'Men'),
            SyllableExample(id: 'de_en', arabic: 'دً', reading: 'Den'),
            SyllableExample(id: 'ke_en', arabic: 'كً', reading: 'Ken'),
          ],
          comparePairs: [ComparePair(first: _be, second: _ben)],
        ),
        HarakatConcept(
          id: 'tenvin_esre',
          symbol: 'ـٍ',
          name: 'İki Esre',
          description: 'Harfin altında iki esre varsa "in" diye okuruz.',
          examples: [
            _bin,
            SyllableExample(id: 'te_in', arabic: 'تٍ', reading: 'Tin'),
            SyllableExample(id: 'me_in', arabic: 'مٍ', reading: 'Min'),
            SyllableExample(id: 'de_in', arabic: 'دٍ', reading: 'Din'),
            SyllableExample(
              id: 'hasedin',
              arabic: 'حَسَدٍ',
              reading: 'Hasedin',
            ),
          ],
          comparePairs: [ComparePair(first: _bi, second: _bin)],
        ),
        HarakatConcept(
          id: 'tenvin_otre',
          symbol: 'ـٌ',
          name: 'İki Ötre',
          description: 'Harfin üstünde iki ötre varsa "un" diye okuruz.',
          examples: [
            _bun,
            SyllableExample(id: 'te_un', arabic: 'تٌ', reading: 'Tun'),
            SyllableExample(id: 'me_un', arabic: 'مٌ', reading: 'Mun'),
            SyllableExample(id: 'de_un', arabic: 'دٌ', reading: 'Dun'),
            SyllableExample(id: 'ehadun', arabic: 'اَحَدٌ', reading: 'Ehadun'),
          ],
          comparePairs: [ComparePair(first: _bu, second: _bun)],
        ),
      ],
      quiz: [
        HarakatQuiz(answer: _ben, options: ['بَ', 'بً']),
        HarakatQuiz(answer: _bin, options: ['بٍ', 'بِ']),
        HarakatQuiz(answer: _bun, options: ['بُ', 'بٌ']),
        HarakatQuiz(
          answer: SyllableExample(id: 'me_en', arabic: 'مً', reading: 'Men'),
          options: ['مٌ', 'مً', 'مٍ'],
        ),
        HarakatQuiz(
          answer: SyllableExample(id: 'de_in', arabic: 'دٍ', reading: 'Din'),
          options: ['دً', 'دٌ', 'دٍ'],
        ),
        HarakatQuiz(
          answer: SyllableExample(id: 'te_un', arabic: 'تٌ', reading: 'Tun'),
          options: ['تٌ', 'تُ', 'تً'],
        ),
      ],
    ),
    HarakatLessonData(
      id: 'harakat_8',
      islandId: 'island_8',
      title: 'Cezm ve Şedde',
      intro: 'Cezm sesi durdurur, şedde ise harfi iki kere okutur. Harfleri birbirine bağlayalım!',
      concepts: [
        HarakatConcept(
          id: 'cezm',
          symbol: 'ـْ',
          name: 'Cezm',
          description: 'Harfin üstünde küçük bir halka. Cezmli harf kendinden önceki harfe bağlanır ve sesi orada durur.',
          examples: [
            SyllableExample(id: 'eb', arabic: 'اَبْ', reading: 'Eb'),
            SyllableExample(id: 'ib', arabic: 'اِبْ', reading: 'İb'),
            SyllableExample(id: 'ub', arabic: 'اُبْ', reading: 'Üb'),
            SyllableExample(id: 'kul', arabic: 'قُلْ', reading: 'Kul'),
            SyllableExample(id: 'lem', arabic: 'لَمْ', reading: 'Lem'),
            SyllableExample(id: 'min', arabic: 'مِنْ', reading: 'Min'),
          ],
          comparePairs: [
            ComparePair(
              first: SyllableExample(id: 'e_ayri', arabic: 'اَ', reading: 'E'),
              second: SyllableExample(id: 'eb', arabic: 'اَبْ', reading: 'Eb'),
              note: 'اَ + بْ → اَبْ',
            ),
            ComparePair(
              first: SyllableExample(
                id: 'ku_ayri',
                arabic: 'قُ',
                reading: 'Ku',
              ),
              second: SyllableExample(
                id: 'kul',
                arabic: 'قُلْ',
                reading: 'Kul',
              ),
              note: 'قُ + لْ → قُلْ',
            ),
          ],
        ),
        HarakatConcept(
          id: 'sedde',
          symbol: 'ـّ',
          name: 'Şedde',
          description: 'Harfin üstünde küçük bir "w". Şeddeli harfi iki kere okuruz: önce durur, sonra harekesiyle okuruz.',
          examples: [
            SyllableExample(id: 'rabbe', arabic: 'رَبَّ', reading: 'Rabbe'),
            SyllableExample(id: 'inne', arabic: 'اِنَّ', reading: 'İnne'),
            SyllableExample(id: 'summe', arabic: 'ثُمَّ', reading: 'Sümme'),
            SyllableExample(id: 'hakka', arabic: 'حَقَّ', reading: 'Hakka'),
          ],
          comparePairs: [
            ComparePair(
              first: SyllableExample(
                id: 'rabebe',
                arabic: 'رَبْ بَ',
                reading: 'Rab-be',
              ),
              second: SyllableExample(
                id: 'rabbe',
                arabic: 'رَبَّ',
                reading: 'Rabbe',
              ),
              note: 'بْ + بَ → بَّ',
            ),
          ],
        ),
      ],
      quiz: [
        HarakatQuiz(
          answer: SyllableExample(id: 'lem', arabic: 'لَمْ', reading: 'Lem'),
          options: ['لَمْ', 'لُمْ', 'لِمْ'],
        ),
        HarakatQuiz(
          answer: SyllableExample(id: 'kul', arabic: 'قُلْ', reading: 'Kul'),
          options: ['قَلْ', 'قُلْ', 'قِلْ'],
        ),
        HarakatQuiz(
          answer: SyllableExample(
            id: 'rabbe',
            arabic: 'رَبَّ',
            reading: 'Rabbe',
          ),
          options: ['رُبَّ', 'رِبَّ', 'رَبَّ'],
        ),
        HarakatQuiz(
          answer: SyllableExample(id: 'inne', arabic: 'اِنَّ', reading: 'İnne'),
          options: ['اِنَّ', 'اَنَّ', 'اُنَّ'],
        ),
      ],
    ),
    HarakatLessonData(
      id: 'harakat_9',
      islandId: 'island_9',
      title: 'Med Harfleri',
      intro: 'Elif, Vav ve Ye bazen sesi uzatır. Bunlara med harfleri denir. Kısa mı, uzun mu? Dinleyelim!',
      concepts: [
        HarakatConcept(
          id: 'med_elif',
          symbol: 'ـَا',
          name: 'Üstün + Elif',
          description: 'Üstünlü harften sonra Elif gelirse "aa" diye uzatırız.',
          examples: [
            SyllableExample(id: 'ba', arabic: 'بَا', reading: 'Bâ'),
            SyllableExample(id: 'ma', arabic: 'مَا', reading: 'Mâ'),
            SyllableExample(id: 'kale', arabic: 'قَالَ', reading: 'Kâle'),
          ],
          comparePairs: [
            ComparePair(
              first: _be,
              second: SyllableExample(id: 'ba', arabic: 'بَا', reading: 'Bâ'),
            ),
          ],
        ),
        HarakatConcept(
          id: 'med_ye',
          symbol: 'ـِي',
          name: 'Esre + Ye',
          description:
              'Esreli harften sonra cezmli Ye gelirse "ii" diye uzatırız.',
          examples: [
            SyllableExample(id: 'bi_uzun', arabic: 'بِي', reading: 'Bî'),
            SyllableExample(id: 'fi', arabic: 'فِي', reading: 'Fî'),
            SyllableExample(id: 'din', arabic: 'دِينِ', reading: 'Dîni'),
          ],
          comparePairs: [
            ComparePair(
              first: _bi,
              second: SyllableExample(
                id: 'bi_uzun',
                arabic: 'بِي',
                reading: 'Bî',
              ),
            ),
          ],
        ),
        HarakatConcept(
          id: 'med_vav',
          symbol: 'ـُو',
          name: 'Ötre + Vav',
          description:
              'Ötreli harften sonra cezmli Vav gelirse "uu" diye uzatırız.',
          examples: [
            SyllableExample(id: 'bu_uzun', arabic: 'بُو', reading: 'Bû'),
            SyllableExample(id: 'nur', arabic: 'نُورٌ', reading: 'Nûrun'),
            SyllableExample(id: 'yekulu', arabic: 'يَقُولُ', reading: 'Yekûlü'),
          ],
          comparePairs: [
            ComparePair(
              first: _bu,
              second: SyllableExample(
                id: 'bu_uzun',
                arabic: 'بُو',
                reading: 'Bû',
              ),
            ),
          ],
        ),
      ],
      quiz: [
        HarakatQuiz(
          answer: SyllableExample(id: 'ba', arabic: 'بَا', reading: 'Bâ'),
          options: ['بَ', 'بَا'],
        ),
        HarakatQuiz(answer: _bi, options: ['بِي', 'بِ']),
        HarakatQuiz(
          answer: SyllableExample(id: 'bu_uzun', arabic: 'بُو', reading: 'Bû'),
          options: ['بُ', 'بُو'],
        ),
        HarakatQuiz(
          answer: SyllableExample(id: 'ma', arabic: 'مَا', reading: 'Mâ'),
          options: ['مَا', 'مَ'],
        ),
        HarakatQuiz(
          answer: SyllableExample(id: 'fi', arabic: 'فِي', reading: 'Fî'),
          options: ['فِ', 'فِي'],
        ),
      ],
    ),
  ];

  static HarakatLessonData harakatLessonForIsland(String islandId) =>
      harakatLessons.firstWhere((h) => h.islandId == islandId);

  // ---------------------------------------------------------------------------
  // Kelimeler Adası
  // ---------------------------------------------------------------------------

  static const List<WordModel> words = [
    // 2 harfli
    WordModel(
      id: 'word_kul',
      arabic: 'قُلْ',
      pieces: ['قُ', 'لْ'],
      reading: 'Kul',
      meaning: 'De ki',
      source: 'İhlas, Felak ve Nas surelerinin ilk kelimesi',
    ),
    WordModel(
      id: 'word_men',
      arabic: 'مَنْ',
      pieces: ['مَ', 'نْ'],
      reading: 'Men',
      meaning: 'Kim',
    ),
    WordModel(
      id: 'word_lem',
      arabic: 'لَمْ',
      pieces: ['لَ', 'مْ'],
      reading: 'Lem',
      meaning: 'Değil, olmadı',
      source: 'İhlas Suresi',
    ),
    WordModel(
      id: 'word_huve',
      arabic: 'هُوَ',
      pieces: ['هُ', 'وَ'],
      reading: 'Hüve',
      meaning: 'O',
      source: 'İhlas Suresi',
    ),
    // 3 harfli
    WordModel(
      id: 'word_ketebe',
      arabic: 'كَتَبَ',
      pieces: ['كَ', 'تَ', 'بَ'],
      reading: 'Ketebe',
      meaning: 'Yazdı',
    ),
    WordModel(
      id: 'word_halaka',
      arabic: 'خَلَقَ',
      pieces: ['خَ', 'لَ', 'قَ'],
      reading: 'Halaka',
      meaning: 'Yarattı',
      source: 'Felak Suresi',
    ),
    WordModel(
      id: 'word_ceale',
      arabic: 'جَعَلَ',
      pieces: ['جَ', 'عَ', 'لَ'],
      reading: 'Ce‘ale',
      meaning: 'Kıldı, yaptı',
    ),
    WordModel(
      id: 'word_ehad',
      arabic: 'اَحَدٌ',
      pieces: ['اَ', 'حَ', 'دٌ'],
      reading: 'Ehadün',
      meaning: 'Bir, tek',
      source: 'İhlas Suresi',
    ),
    WordModel(
      id: 'word_hasede',
      arabic: 'حَسَدَ',
      pieces: ['حَ', 'سَ', 'دَ'],
      reading: 'Hasede',
      meaning: 'Kıskandı',
      source: 'Felak Suresi',
    ),
    // 4 harfli
    WordModel(
      id: 'word_kevser',
      arabic: 'كَوْثَرْ',
      pieces: ['كَ', 'وْ', 'ثَ', 'رْ'],
      reading: 'Kevser',
      meaning: 'Bol nimet, cennetteki ırmak',
      source: 'Kevser Suresi',
    ),
    WordModel(
      id: 'word_ebter',
      arabic: 'اَبْتَرْ',
      pieces: ['اَ', 'بْ', 'تَ', 'رْ'],
      reading: 'Ebter',
      meaning: 'Soyu kesik',
      source: 'Kevser Suresi',
    ),
    WordModel(
      id: 'word_vesvese',
      arabic: 'وَسْوَسَ',
      pieces: ['وَ', 'سْ', 'وَ', 'سَ'],
      reading: 'Vesvese',
      meaning: 'Kötü düşünce fısıldadı',
      source: 'Nas Suresi (vesvâs)',
    ),
  ];

  static WordModel word(String id) => words.firstWhere((w) => w.id == id);

  /// Kelime parçasının temel harfine göre bağlanma bilgisi.
  static bool pieceJoinsNext(String piece) {
    const nonJoining = {'ا', 'أ', 'إ', 'آ', 'د', 'ذ', 'ر', 'ز', 'و', 'ؤ', 'ء'};
    return piece.isNotEmpty && !nonJoining.contains(piece.substring(0, 1));
  }

  // ---------------------------------------------------------------------------
  // Sureler ve Dualar
  // ---------------------------------------------------------------------------

  static const List<SurahModel> surahs = [
    SurahModel(
      id: 'subhaneke',
      title: 'Sübhaneke',
      arabicTitle: 'سُبْحَانَكَ',
      isDua: true,
      summary: 'Namaza başlarken okuruz. Allah’ı över, O’nun her şeyden yüce olduğunu söyleriz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'سُبْحَانَكَ اللّٰهُمَّ وَبِحَمْدِكَ',
          transliteration: 'Sübhânekellâhümme ve bi hamdik',
          meaning: 'Allah’ım! Seni her türlü eksiklikten uzak tutar, överim.',
        ),
        AyahModel(
          number: 2,
          arabic: 'وَتَبَارَكَ اسْمُكَ وَتَعَالٰى جَدُّكَ',
          transliteration: 've tebârekesmük ve teâlâ ceddük',
          meaning: 'Senin adın mübarektir, şanın çok yücedir.',
        ),
        AyahModel(
          number: 3,
          arabic: 'وَجَلَّ ثَنَاؤُكَ وَلَا اِلٰهَ غَيْرُكَ',
          transliteration: 've celle senâük ve lâ ilâhe ğayruk',
          meaning: 'Övgün yücedir. Senden başka ilah yoktur.',
        ),
      ],
    ),
    SurahModel(
      id: 'euzu',
      title: 'Eûzü Besmele',
      arabicTitle: 'اَعُوذُ بِاللّٰهِ',
      isDua: true,
      summary: 'Kur’an okumaya ve namazda Fâtiha’ya başlarken okuruz. Şeytandan Allah’a sığınır, Allah’ın adıyla başlarız.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اَعُوذُ بِاللّٰهِ مِنَ الشَّيْطَانِ الرَّج۪يمِ',
          transliteration: 'E‘ûzü billâhi mineş şeytânir racîm',
          meaning: 'Kovulmuş şeytandan Allah’a sığınırım.',
        ),
        AyahModel(
          number: 2,
          arabic: 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّح۪يمِ',
          transliteration: 'Bismillâhirrahmânirrahîm',
          meaning: 'Rahmân ve Rahîm olan Allah’ın adıyla.',
        ),
      ],
    ),
    SurahModel(
      id: 'fatiha',
      title: 'Fâtiha Suresi',
      arabicTitle: 'اَلْفَاتِحَة',
      summary: 'Kur’an’ın ilk suresidir. Allah’a teşekkür eder, bize doğru yolu göstermesini dileriz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّح۪يمِ',
          transliteration: 'Bismillâhirrahmânirrahîm',
          meaning: 'Rahmân ve Rahîm olan Allah’ın adıyla.',
        ),
        AyahModel(
          number: 2,
          arabic: 'اَلْحَمْدُ لِلّٰهِ رَبِّ الْعَالَم۪ينَ',
          transliteration: 'Elhamdü lillâhi rabbil âlemîn',
          meaning: 'Bütün övgüler, âlemlerin Rabbi Allah’adır.',
        ),
        AyahModel(
          number: 3,
          arabic: 'اَلرَّحْمٰنِ الرَّح۪يمِ',
          transliteration: 'Errahmânirrahîm',
          meaning: 'O, çok merhametlidir, çok bağışlayıcıdır.',
        ),
        AyahModel(
          number: 4,
          arabic: 'مَالِكِ يَوْمِ الدّ۪ينِ',
          transliteration: 'Mâliki yevmiddîn',
          meaning: 'Hesap gününün sahibidir.',
        ),
        AyahModel(
          number: 5,
          arabic: 'اِيَّاكَ نَعْبُدُ وَاِيَّاكَ نَسْتَع۪ينُ',
          transliteration: 'İyyâke na‘büdü ve iyyâke neste‘în',
          meaning: 'Yalnız Sana ibadet eder, yalnız Senden yardım isteriz.',
        ),
        AyahModel(
          number: 6,
          arabic: 'اِهْدِنَا الصِّرَاطَ الْمُسْتَق۪يمَ',
          transliteration: 'İhdinas sırâtal müstakîm',
          meaning: 'Bizi doğru yola ilet.',
        ),
        AyahModel(
          number: 7,
          arabic: 'صِرَاطَ الَّذ۪ينَ اَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّٓالّ۪ينَ',
          transliteration: 'Sırâtallezîne en‘amte aleyhim ğayril mağdûbi aleyhim veleddâllîn',
          meaning: 'Nimet verdiğin kimselerin yoluna; gazaba uğrayanların ve yolunu kaybedenlerin yoluna değil.',
        ),
      ],
    ),
    SurahModel(
      id: 'fil',
      title: 'Fil Suresi',
      arabicTitle: 'اَلْف۪يل',
      summary: 'Kâbe’yi yıkmak için fillerle gelen orduyu Allah, gönderdiği kuşlarla durdurdu. Allah evini korur.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اَلَمْ تَرَ كَيْفَ فَعَلَ رَبُّكَ بِاَصْحَابِ الْف۪يلِ',
          transliteration: 'Elem tera keyfe fe‘ale rabbüke bi ashâbil fîl',
          meaning: 'Rabbinin fil sahiplerine ne yaptığını görmedin mi?',
        ),
        AyahModel(
          number: 2,
          arabic: 'اَلَمْ يَجْعَلْ كَيْدَهُمْ ف۪ي تَضْل۪يلٍ',
          transliteration: 'Elem yec‘al keydehüm fî tadlîl',
          meaning: 'Onların tuzaklarını boşa çıkarmadı mı?',
        ),
        AyahModel(
          number: 3,
          arabic: 'وَاَرْسَلَ عَلَيْهِمْ طَيْرًا اَبَاب۪يلَ',
          transliteration: 'Ve ersele aleyhim tayran ebâbîl',
          meaning: 'Üzerlerine sürü sürü kuşlar gönderdi.',
        ),
        AyahModel(
          number: 4,
          arabic: 'تَرْم۪يهِمْ بِحِجَارَةٍ مِنْ سِجّ۪يلٍ',
          transliteration: 'Termîhim bi hicâratin min siccîl',
          meaning: 'Kuşlar onlara pişmiş çamurdan taşlar atıyordu.',
        ),
        AyahModel(
          number: 5,
          arabic: 'فَجَعَلَهُمْ كَعَصْفٍ مَأْكُولٍ',
          transliteration: 'Fece‘alehüm ke‘asfin me’kûl',
          meaning: 'Sonunda onları yenmiş ekin yaprağı gibi yaptı.',
        ),
      ],
    ),
    SurahModel(
      id: 'kureys',
      title: 'Kureyş Suresi',
      arabicTitle: 'قُرَيْش',
      summary: 'Allah, Mekke halkına yolculuklarında güven, yiyecek ve huzur verdi. Bu nimetler için O’na ibadet etmeliyiz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'لِا۪يلَافِ قُرَيْشٍ',
          transliteration: 'Li îlâfi kurayş',
          meaning: 'Kureyş’i alıştırdığı için,',
        ),
        AyahModel(
          number: 2,
          arabic: 'ا۪يلَافِهِمْ رِحْلَةَ الشِّتَٓاءِ وَالصَّيْفِ',
          transliteration: 'Îlâfihim rıhleteş şitâi ves sayf',
          meaning: 'Onları kış ve yaz yolculuklarına alıştırdığı için,',
        ),
        AyahModel(
          number: 3,
          arabic: 'فَلْيَعْبُدُوا رَبَّ هٰذَا الْبَيْتِ',
          transliteration: 'Felya‘büdû rabbe hâzel beyt',
          meaning: 'Bu evin (Kâbe’nin) Rabbine ibadet etsinler.',
        ),
        AyahModel(
          number: 4,
          arabic: 'اَلَّذ۪ٓي اَطْعَمَهُمْ مِنْ جُوعٍ وَاٰمَنَهُمْ مِنْ خَوْفٍ',
          transliteration: 'Ellezî et‘amehüm min cû‘in ve âmenehüm min havf',
          meaning: 'O, onları açlıktan doyurdu ve korkudan emin kıldı.',
        ),
      ],
    ),
    SurahModel(
      id: 'maun',
      title: 'Mâûn Suresi',
      arabicTitle: 'اَلْمَاعُون',
      summary: 'Yetimi korumak, yoksulu doyurmak, namazı özenle kılmak ve küçük yardımları esirgememek güzel davranışlardır.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اَرَاَيْتَ الَّذ۪ي يُكَذِّبُ بِالدّ۪ينِ',
          transliteration: 'Eraeytellezî yükezzibü bid dîn',
          meaning: 'Dini yalanlayanı gördün mü?',
        ),
        AyahModel(
          number: 2,
          arabic: 'فَذٰلِكَ الَّذ۪ي يَدُعُّ الْيَت۪يمَ',
          transliteration: 'Fezâlikellezî yedu‘‘ul yetîm',
          meaning: 'İşte o, yetimi itip kakar,',
        ),
        AyahModel(
          number: 3,
          arabic: 'وَلَا يَحُضُّ عَلٰى طَعَامِ الْمِسْك۪ينِ',
          transliteration: 'Ve lâ yehuddu alâ ta‘âmil miskîn',
          meaning: 'Yoksulu doyurmaya teşvik etmez.',
        ),
        AyahModel(
          number: 4,
          arabic: 'فَوَيْلٌ لِلْمُصَلّ۪ينَ',
          transliteration: 'Fe veylün lil musallîn',
          meaning: 'Yazıklar olsun o namaz kılanlara ki,',
        ),
        AyahModel(
          number: 5,
          arabic: 'اَلَّذ۪ينَ هُمْ عَنْ صَلَاتِهِمْ سَاهُونَ',
          transliteration: 'Ellezîne hüm an salâtihim sâhûn',
          meaning: 'Onlar namazlarını önemsemezler,',
        ),
        AyahModel(
          number: 6,
          arabic: 'اَلَّذ۪ينَ هُمْ يُرَٓاؤُ۫نَ',
          transliteration: 'Ellezîne hüm yürâûn',
          meaning: 'Onlar gösteriş yaparlar,',
        ),
        AyahModel(
          number: 7,
          arabic: 'وَيَمْنَعُونَ الْمَاعُونَ',
          transliteration: 'Ve yemne‘ûnel mâ‘ûn',
          meaning: 'Ve küçük yardımları bile esirgerler.',
        ),
      ],
    ),
    SurahModel(
      id: 'kevser',
      title: 'Kevser Suresi',
      arabicTitle: 'اَلْكَوْثَر',
      summary: 'Allah Peygamberimize bol nimet vermiştir. Biz de şükretmek için namaz kılar, kurban keseriz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اِنَّٓا اَعْطَيْنَاكَ الْكَوْثَرَ',
          transliteration: 'İnnâ a‘taynâkel kevser',
          meaning: 'Biz sana Kevser’i (bol nimeti) verdik.',
        ),
        AyahModel(
          number: 2,
          arabic: 'فَصَلِّ لِرَبِّكَ وَانْحَرْ',
          transliteration: 'Fesalli li rabbike venhar',
          meaning: 'Öyleyse Rabbin için namaz kıl ve kurban kes.',
        ),
        AyahModel(
          number: 3,
          arabic: 'اِنَّ شَانِئَكَ هُوَ الْاَبْتَرُ',
          transliteration: 'İnne şânieke hüvel ebter',
          meaning: 'Asıl soyu kesik olan, sana kin besleyendir.',
        ),
      ],
    ),
    SurahModel(
      id: 'kafirun',
      title: 'Kâfirûn Suresi',
      arabicTitle: 'اَلْكَافِرُون',
      summary: 'Biz yalnızca Allah’a ibadet ederiz. Herkesin dini kendinedir.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'قُلْ يَٓا اَيُّهَا الْكَافِرُونَ',
          transliteration: 'Kul yâ eyyühel kâfirûn',
          meaning: 'De ki: Ey kâfirler!',
        ),
        AyahModel(
          number: 2,
          arabic: 'لَٓا اَعْبُدُ مَا تَعْبُدُونَ',
          transliteration: 'Lâ a‘büdü mâ ta‘büdûn',
          meaning: 'Ben sizin taptıklarınıza tapmam.',
        ),
        AyahModel(
          number: 3,
          arabic: 'وَلَٓا اَنْتُمْ عَابِدُونَ مَٓا اَعْبُدُ',
          transliteration: 'Ve lâ entüm âbidûne mâ a‘büd',
          meaning: 'Siz de benim ibadet ettiğime ibadet etmiyorsunuz.',
        ),
        AyahModel(
          number: 4,
          arabic: 'وَلَٓا اَنَا۬ عَابِدٌ مَا عَبَدْتُمْ',
          transliteration: 'Ve lâ ene âbidün mâ abedtüm',
          meaning: 'Ben de sizin taptıklarınıza tapacak değilim.',
        ),
        AyahModel(
          number: 5,
          arabic: 'وَلَٓا اَنْتُمْ عَابِدُونَ مَٓا اَعْبُدُ',
          transliteration: 'Ve lâ entüm âbidûne mâ a‘büd',
          meaning: 'Siz de benim ibadet ettiğime ibadet edecek değilsiniz.',
        ),
        AyahModel(
          number: 6,
          arabic: 'لَكُمْ د۪ينُكُمْ وَلِيَ د۪ينِ',
          transliteration: 'Leküm dînüküm ve liye dîn',
          meaning: 'Sizin dininiz size, benim dinim bana.',
        ),
      ],
    ),
    SurahModel(
      id: 'nasr',
      title: 'Nasr Suresi',
      arabicTitle: 'اَلنَّصْر',
      summary: 'Allah’ın yardımı gelince insanlar bölük bölük İslam’a girdi. Her zaman Allah’ı överek O’ndan bağışlanma dileriz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اِذَا جَٓاءَ نَصْرُ اللّٰهِ وَالْفَتْحُ',
          transliteration: 'İzâ câe nasrullâhi vel feth',
          meaning: 'Allah’ın yardımı ve fetih geldiğinde,',
        ),
        AyahModel(
          number: 2,
          arabic:
              'وَرَاَيْتَ النَّاسَ يَدْخُلُونَ ف۪ي د۪ينِ اللّٰهِ اَفْوَاجًا',
          transliteration: 'Ve raeyten nâse yedhulûne fî dînillâhi efvâcâ',
          meaning:
              'İnsanların bölük bölük Allah’ın dinine girdiğini gördüğünde,',
        ),
        AyahModel(
          number: 3,
          arabic: 'فَسَبِّحْ بِحَمْدِ رَبِّكَ وَاسْتَغْفِرْهُ اِنَّهُ كَانَ تَوَّابًا',
          transliteration:
              'Fesebbih bi hamdi rabbike vestağfirh, innehû kâne tevvâbâ',
          meaning: 'Rabbini överek tesbih et ve O’ndan bağışlanma dile. O, tövbeleri çok kabul edendir.',
        ),
      ],
    ),
    SurahModel(
      id: 'tebbet',
      title: 'Tebbet Suresi',
      arabicTitle: 'اَلْمَسَد',
      summary: 'Peygamberimize düşmanlık eden Ebû Leheb’in malı ona fayda vermedi. Kötülük, sahibine zarar verir.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'تَبَّتْ يَدَٓا اَب۪ي لَهَبٍ وَتَبَّ',
          transliteration: 'Tebbet yedâ ebî lehebin ve tebb',
          meaning: 'Ebû Leheb’in iki eli kurusun, kurudu da.',
        ),
        AyahModel(
          number: 2,
          arabic: 'مَٓا اَغْنٰى عَنْهُ مَالُهُ وَمَا كَسَبَ',
          transliteration: 'Mâ ağnâ anhü mâlühû ve mâ keseb',
          meaning: 'Malı ve kazandıkları ona fayda vermedi.',
        ),
        AyahModel(
          number: 3,
          arabic: 'سَيَصْلٰى نَارًا ذَاتَ لَهَبٍ',
          transliteration: 'Seyaslâ nâran zâte leheb',
          meaning: 'O, alevli bir ateşe girecek.',
        ),
        AyahModel(
          number: 4,
          arabic: 'وَامْرَاَتُهُ حَمَّالَةَ الْحَطَبِ',
          transliteration: 'Vemraetühû hammâletel hatab',
          meaning: 'Odun taşıyıcısı olan karısı da.',
        ),
        AyahModel(
          number: 5,
          arabic: 'ف۪ي ج۪يدِهَا حَبْلٌ مِنْ مَسَدٍ',
          transliteration: 'Fî cîdihâ hablün min mesed',
          meaning: 'Boynunda hurma lifinden bir ip olduğu hâlde.',
        ),
      ],
    ),
    SurahModel(
      id: 'ihlas',
      title: 'İhlâs Suresi',
      arabicTitle: 'اَلْإِخْلَاص',
      summary: 'Allah birdir. Hiçbir şeye muhtaç değildir. O doğmamış ve doğurmamıştır. Hiçbir şey O’na benzemez.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'قُلْ هُوَ اللّٰهُ اَحَدٌ',
          transliteration: 'Kul hüvallâhü ehad',
          meaning: 'De ki: O Allah birdir.',
        ),
        AyahModel(
          number: 2,
          arabic: 'اَللّٰهُ الصَّمَدُ',
          transliteration: 'Allâhüs samed',
          meaning: 'Allah hiçbir şeye muhtaç değildir, her şey O’na muhtaçtır.',
        ),
        AyahModel(
          number: 3,
          arabic: 'لَمْ يَلِدْ وَلَمْ يُولَدْ',
          transliteration: 'Lem yelid ve lem yûled',
          meaning: 'O doğurmamış ve doğmamıştır.',
        ),
        AyahModel(
          number: 4,
          arabic: 'وَلَمْ يَكُنْ لَهُ كُفُوًا اَحَدٌ',
          transliteration: 'Ve lem yekün lehû küfüven ehad',
          meaning: 'Hiçbir şey O’na denk değildir.',
        ),
      ],
    ),
    SurahModel(
      id: 'felak',
      title: 'Felak Suresi',
      arabicTitle: 'اَلْفَلَق',
      summary: 'Sabahın Rabbi olan Allah’a sığınırız. Karanlığın, büyünün ve kıskançlığın kötülüğünden bizi korumasını dileriz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'قُلْ اَعُوذُ بِرَبِّ الْفَلَقِ',
          transliteration: 'Kul e‘ûzü bi rabbil felak',
          meaning: 'De ki: Sabahın Rabbine sığınırım,',
        ),
        AyahModel(
          number: 2,
          arabic: 'مِنْ شَرِّ مَا خَلَقَ',
          transliteration: 'Min şerri mâ halak',
          meaning: 'Yarattığı şeylerin kötülüğünden,',
        ),
        AyahModel(
          number: 3,
          arabic: 'وَمِنْ شَرِّ غَاسِقٍ اِذَا وَقَبَ',
          transliteration: 'Ve min şerri ğâsikın izâ vekab',
          meaning: 'Karanlığı çöken gecenin kötülüğünden,',
        ),
        AyahModel(
          number: 4,
          arabic: 'وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ',
          transliteration: 'Ve min şerrin neffâsâti fil ukad',
          meaning: 'Düğümlere üfleyenlerin kötülüğünden,',
        ),
        AyahModel(
          number: 5,
          arabic: 'وَمِنْ شَرِّ حَاسِدٍ اِذَا حَسَدَ',
          transliteration: 'Ve min şerri hâsidin izâ hased',
          meaning: 'Ve kıskandığı zaman kıskancın kötülüğünden.',
        ),
      ],
    ),
    SurahModel(
      id: 'nas',
      title: 'Nâs Suresi',
      arabicTitle: 'اَلنَّاس',
      summary: 'İnsanların Rabbi, Melik’i ve İlahı olan Allah’a sığınırız. Kalbimize kötü düşünceler fısıldayanlardan bizi korur.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'قُلْ اَعُوذُ بِرَبِّ النَّاسِ',
          transliteration: 'Kul e‘ûzü bi rabbin nâs',
          meaning: 'De ki: İnsanların Rabbine sığınırım,',
        ),
        AyahModel(
          number: 2,
          arabic: 'مَلِكِ النَّاسِ',
          transliteration: 'Melikin nâs',
          meaning: 'İnsanların Melik’ine (sahibine),',
        ),
        AyahModel(
          number: 3,
          arabic: 'اِلٰهِ النَّاسِ',
          transliteration: 'İlâhin nâs',
          meaning: 'İnsanların İlahına,',
        ),
        AyahModel(
          number: 4,
          arabic: 'مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ',
          transliteration: 'Min şerril vesvâsil hannâs',
          meaning: 'Sinsice fısıldayıp kaçanın kötülüğünden,',
        ),
        AyahModel(
          number: 5,
          arabic: 'اَلَّذ۪ي يُوَسْوِسُ ف۪ي صُدُورِ النَّاسِ',
          transliteration: 'Ellezî yüvesvisü fî sudûrin nâs',
          meaning: 'O ki insanların kalplerine kötü düşünceler fısıldar,',
        ),
        AyahModel(
          number: 6,
          arabic: 'مِنَ الْجِنَّةِ وَالنَّاسِ',
          transliteration: 'Minel cinneti ven nâs',
          meaning: 'Cinlerden de, insanlardan da.',
        ),
      ],
    ),
    SurahModel(
      id: 'tesbihat',
      title: 'Rükû ve Secde Tesbihleri',
      arabicTitle: 'سُبْحَانَ رَبِّيَ',
      isDua: true,
      summary: 'Namazda rükûda, rükûdan kalkarken ve secdede okuduğumuz kısa sözlerdir. Rükû ve secde tesbihleri üçer kez söylenir.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'سُبْحَانَ رَبِّيَ الْعَظ۪يمِ',
          transliteration: 'Sübhâne rabbiyel azîm (rükûda)',
          meaning: 'Yüce Rabbim her türlü eksiklikten uzaktır.',
        ),
        AyahModel(
          number: 2,
          arabic: 'سَمِعَ اللّٰهُ لِمَنْ حَمِدَهُ',
          transliteration: 'Semi‘allâhü limen hamideh (rükûdan kalkarken)',
          meaning: 'Allah, kendisine hamd edeni işitir.',
        ),
        AyahModel(
          number: 3,
          arabic: 'رَبَّنَا لَكَ الْحَمْدُ',
          transliteration: 'Rabbenâ lekel hamd',
          meaning: 'Rabbimiz! Hamd sana mahsustur.',
        ),
        AyahModel(
          number: 4,
          arabic: 'سُبْحَانَ رَبِّيَ الْاَعْلٰى',
          transliteration: 'Sübhâne rabbiyel a‘lâ (secdede)',
          meaning: 'En yüce Rabbim her türlü eksiklikten uzaktır.',
        ),
      ],
    ),
    SurahModel(
      id: 'ettehiyyatu',
      title: 'Ettehiyyâtü',
      arabicTitle: 'اَلتَّحِيَّاتُ',
      isDua: true,
      summary: 'Namazda her oturuşta okuruz. Allah’ı selamlar, Peygamberimize ve iyi kullara selam verir, şehadet getiririz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اَلتَّحِيَّاتُ لِلّٰهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ',
          transliteration: 'Ettehiyyâtü lillâhi vessalevâtü vettayyibât',
          meaning: 'Bütün selamlar, dualar ve güzel sözler Allah içindir.',
        ),
        AyahModel(
          number: 2,
          arabic: 'اَلسَّلَامُ عَلَيْكَ اَيُّهَا النَّبِيُّ وَرَحْمَةُ اللّٰهِ وَبَرَكَاتُهُ',
          transliteration:
              'Esselâmü aleyke eyyühen nebiyyü ve rahmetullâhi ve berakâtüh',
          meaning: 'Ey Peygamber! Allah’ın selamı, rahmeti ve bereketi senin üzerine olsun.',
        ),
        AyahModel(
          number: 3,
          arabic: 'اَلسَّلَامُ عَلَيْنَا وَعَلٰى عِبَادِ اللّٰهِ الصَّالِح۪ينَ',
          transliteration: 'Esselâmü aleynâ ve alâ ibâdillâhis sâlihîn',
          meaning:
              'Selam bizim üzerimize ve Allah’ın iyi kullarının üzerine olsun.',
        ),
        AyahModel(
          number: 4,
          arabic: 'اَشْهَدُ اَنْ لَٓا اِلٰهَ اِلَّا اللّٰهُ وَاَشْهَدُ اَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
          transliteration: 'Eşhedü en lâ ilâhe illallâh ve eşhedü enne Muhammeden abdühû ve rasûlüh',
          meaning: 'Şahitlik ederim ki Allah’tan başka ilah yoktur. Yine şahitlik ederim ki Muhammed O’nun kulu ve elçisidir.',
        ),
      ],
    ),
    SurahModel(
      id: 'salli',
      title: 'Allâhümme Salli',
      arabicTitle: 'اَللّٰهُمَّ صَلِّ',
      isDua: true,
      summary: 'Ettehiyyâtü’den sonra okuruz. Peygamberimiz ve ailesi için Allah’tan rahmet dileriz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اَللّٰهُمَّ صَلِّ عَلٰى مُحَمَّدٍ وَعَلٰى اٰلِ مُحَمَّدٍ',
          transliteration: 'Allâhümme salli alâ Muhammedin ve alâ âli Muhammed',
          meaning: 'Allah’ım! Muhammed’e ve Muhammed’in ailesine rahmet eyle,',
        ),
        AyahModel(
          number: 2,
          arabic: 'كَمَا صَلَّيْتَ عَلٰى اِبْرٰه۪يمَ وَعَلٰى اٰلِ اِبْرٰه۪يمَ',
          transliteration: 'Kemâ salleyte alâ İbrâhîme ve alâ âli İbrâhîm',
          meaning: 'İbrahim’e ve İbrahim’in ailesine rahmet ettiğin gibi.',
        ),
        AyahModel(
          number: 3,
          arabic: 'اِنَّكَ حَم۪يدٌ مَج۪يدٌ',
          transliteration: 'İnneke hamîdün mecîd',
          meaning: 'Şüphesiz sen övülmeye layıksın, şanı yücesin.',
        ),
      ],
    ),
    SurahModel(
      id: 'barik',
      title: 'Allâhümme Bârik',
      arabicTitle: 'اَللّٰهُمَّ بَارِكْ',
      isDua: true,
      summary: 'Allâhümme Salli’den sonra okuruz. Peygamberimiz ve ailesi için Allah’tan bereket dileriz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اَللّٰهُمَّ بَارِكْ عَلٰى مُحَمَّدٍ وَعَلٰى اٰلِ مُحَمَّدٍ',
          transliteration: 'Allâhümme bârik alâ Muhammedin ve alâ âli Muhammed',
          meaning: 'Allah’ım! Muhammed’e ve Muhammed’in ailesine bereket ver,',
        ),
        AyahModel(
          number: 2,
          arabic: 'كَمَا بَارَكْتَ عَلٰى اِبْرٰه۪يمَ وَعَلٰى اٰلِ اِبْرٰه۪يمَ',
          transliteration: 'Kemâ bârekte alâ İbrâhîme ve alâ âli İbrâhîm',
          meaning: 'İbrahim’e ve İbrahim’in ailesine bereket verdiğin gibi.',
        ),
        AyahModel(
          number: 3,
          arabic: 'اِنَّكَ حَم۪يدٌ مَج۪يدٌ',
          transliteration: 'İnneke hamîdün mecîd',
          meaning: 'Şüphesiz sen övülmeye layıksın, şanı yücesin.',
        ),
      ],
    ),
    SurahModel(
      id: 'rabbena',
      title: 'Rabbenâ Duaları',
      arabicTitle: 'رَبَّنَا',
      isDua: true,
      summary: 'Namazın sonunda okuduğumuz dualardır. Dünyada ve ahirette iyilik, kendimiz, annemiz, babamız ve bütün müminler için bağışlanma dileriz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'رَبَّنَٓا اٰتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْاٰخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
          transliteration: 'Rabbenâ âtinâ fid dünyâ haseneten ve fil âhirati haseneten ve kınâ azâben nâr',
          meaning: 'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateşin azabından koru.',
        ),
        AyahModel(
          number: 2,
          arabic: 'رَبَّنَا اغْفِرْ ل۪ي وَلِوَالِدَيَّ وَلِلْمُؤْمِن۪ينَ يَوْمَ يَقُومُ الْحِسَابُ',
          transliteration: 'Rabbenağfirlî ve li vâlideyye ve lil mü’minîne yevme yekûmül hisâb',
          meaning: 'Rabbimiz! Hesap gününde beni, annemi, babamı ve bütün müminleri bağışla.',
        ),
      ],
    ),
    SurahModel(
      id: 'kunut1',
      title: 'Kunut Duası 1',
      arabicTitle: 'اَللّٰهُمَّ اِنَّا نَسْتَع۪ينُكَ',
      isDua: true,
      summary: 'Vitir namazının üçüncü rekâtında okunan iki kunut duasının birincisidir. Allah’tan yardım ve bağışlanma dileriz.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اَللّٰهُمَّ اِنَّا نَسْتَع۪ينُكَ وَنَسْتَغْفِرُكَ وَنَسْتَهْد۪يكَ',
          transliteration:
              'Allâhümme innâ nesteînüke ve nestağfirüke ve nestehdîk',
          meaning: 'Allah’ım! Senden yardım ister, bağışlanma diler ve doğru yolu göstermeni dileriz.',
        ),
        AyahModel(
          number: 2,
          arabic: 'وَنُؤْمِنُ بِكَ وَنَتُوبُ اِلَيْكَ وَنَتَوَكَّلُ عَلَيْكَ',
          transliteration:
              'Ve nü’minü bike ve netûbü ileyke ve netevekkelü aleyk',
          meaning: 'Sana inanır, sana tövbe eder ve sana güveniriz.',
        ),
        AyahModel(
          number: 3,
          arabic: 'وَنُثْن۪ي عَلَيْكَ الْخَيْرَ كُلَّهُ نَشْكُرُكَ وَلَا نَكْفُرُكَ',
          transliteration:
              'Ve nüsnî aleykel hayra küllehû neşkürüke ve lâ nekfürük',
          meaning: 'Bütün iyilikleri sana yakıştırarak seni överiz. Sana şükreder, nankörlük etmeyiz.',
        ),
        AyahModel(
          number: 4,
          arabic: 'وَنَخْلَعُ وَنَتْرُكُ مَنْ يَفْجُرُكَ',
          transliteration: 'Ve nahleu ve netrükü men yefcürük',
          meaning: 'Sana karşı geleni bırakır, ondan uzak dururuz.',
        ),
      ],
    ),
    SurahModel(
      id: 'kunut2',
      title: 'Kunut Duası 2',
      arabicTitle: 'اَللّٰهُمَّ اِيَّاكَ نَعْبُدُ',
      isDua: true,
      summary: 'Kunut dualarının ikincisidir. Yalnız Allah’a kulluk ettiğimizi söyler, rahmetini umar, azabından korkarız.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اَللّٰهُمَّ اِيَّاكَ نَعْبُدُ وَلَكَ نُصَلّ۪ي وَنَسْجُدُ',
          transliteration:
              'Allâhümme iyyâke na‘büdü ve leke nüsallî ve nescüdü',
          meaning: 'Allah’ım! Yalnız sana kulluk eder, senin için namaz kılar ve secde ederiz.',
        ),
        AyahModel(
          number: 2,
          arabic: 'وَاِلَيْكَ نَسْعٰى وَنَحْفِدُ نَرْجُو رَحْمَتَكَ وَنَخْشٰى عَذَابَكَ',
          transliteration:
              'Ve ileyke nes‘â ve nahfidü nercû rahmeteke ve nahşâ azâbek',
          meaning:
              'Sana koşar, sana yöneliriz. Rahmetini umar, azabından korkarız.',
        ),
        AyahModel(
          number: 3,
          arabic: 'اِنَّ عَذَابَكَ بِالْكُفَّارِ مُلْحِقٌ',
          transliteration: 'İnne azâbeke bil küffâri mülhık',
          meaning: 'Şüphesiz senin azabın inkârcılara ulaşır.',
        ),
      ],
    ),
  ];

  static SurahModel surah(String id) => surahs.firstWhere((s) => s.id == id);

  /// Yetişkin okuma sayfası için seçme ayetler (adada yer almaz).
  /// Uzun ayetler okumayı kolaylaştırmak için anlam bölümlerine ayrılmıştır.
  static const List<SurahModel> practiceAyahs = [
    SurahModel(
      id: 'ayetelkursi',
      title: 'Âyetü’l-Kürsî',
      arabicTitle: 'اٰيَةُ الْكُرْسِيِّ',
      summary:
          'Bakara Suresi 255. ayet. Allah’ın birliğini, ilmini ve kudretini anlatır; '
          'namazlardan sonra ve yatmadan önce okunması tavsiye edilir.',
      ayahs: [
        AyahModel(
          number: 1,
          arabic: 'اَللّٰهُ لَٓا اِلٰهَ اِلَّا هُوَ اَلْحَيُّ الْقَيُّومُ',
          transliteration: 'Allâhü lâ ilâhe illâ hû, el-hayyül-kayyûm',
          meaning: 'Allah, O’ndan başka ilah yoktur. Diridir, her şeyi ayakta tutandır.',
        ),
        AyahModel(
          number: 2,
          arabic: 'لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ',
          transliteration: 'Lâ te’huzühû sinetün ve lâ nevm',
          meaning: 'O’nu ne uyuklama ne de uyku tutar.',
        ),
        AyahModel(
          number: 3,
          arabic: 'لَهُ مَا فِي السَّمٰوَاتِ وَمَا فِي الْاَرْضِ',
          transliteration: 'Lehû mâ fis-semâvâti ve mâ fil-ard',
          meaning: 'Göklerde ve yerde ne varsa O’nundur.',
        ),
        AyahModel(
          number: 4,
          arabic: 'مَنْ ذَا الَّذ۪ي يَشْفَعُ عِنْدَهُٓ اِلَّا بِاِذْنِه۪',
          transliteration: 'Men zellezî yeşfeu indehû illâ bi-iznih',
          meaning: 'O’nun izni olmadan katında kim şefaat edebilir?',
        ),
        AyahModel(
          number: 5,
          arabic: 'يَعْلَمُ مَا بَيْنَ اَيْد۪يهِمْ وَمَا خَلْفَهُمْ',
          transliteration: 'Ya‘lemü mâ beyne eydîhim ve mâ halfehüm',
          meaning: 'O, kulların önlerindekini ve arkalarındakini bilir.',
        ),
        AyahModel(
          number: 6,
          arabic:
              'وَلَا يُح۪يطُونَ بِشَيْءٍ مِنْ عِلْمِه۪ٓ اِلَّا بِمَا شَٓاءَ',
          transliteration: 'Ve lâ yuhîtûne bi-şey’in min ilmihî illâ bimâ şâ’',
          meaning: 'Onlar, O’nun dilediği kadarı dışında ilminden hiçbir şeyi kavrayamazlar.',
        ),
        AyahModel(
          number: 7,
          arabic: 'وَسِعَ كُرْسِيُّهُ السَّمٰوَاتِ وَالْاَرْضَ',
          transliteration: 'Vesia kürsiyyühüs-semâvâti vel-ard',
          meaning: 'O’nun kürsüsü gökleri ve yeri kaplar.',
        ),
        AyahModel(
          number: 8,
          arabic: 'وَلَا يَؤُ۫دُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظ۪يمُ',
          transliteration: 'Ve lâ yeûdühû hıfzuhümâ, ve hüvel-aliyyül-azîm',
          meaning: 'Gökleri ve yeri korumak O’na ağır gelmez. O çok yücedir, çok büyüktür.',
        ),
      ],
    ),
  ];

  /// Sure, dua ya da seçme ayeti kimliğiyle bulur.
  static SurahModel reading(String id) =>
      [...surahs, ...practiceAyahs].firstWhere((s) => s.id == id);
}
