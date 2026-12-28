import 'voice_lines.dart';

/// Tekerlemenin bir dizesi. [arabic] verilirse dize okunurken harfler büyük
/// gösterilir.
class RhymeLine {
  const RhymeLine(this.text, {this.arabic});
  final String text;
  final String? arabic;
}

/// Harfleri ezberletmek için ezgili tekerleme.
class Rhyme {
  const Rhyme({
    required this.id,
    required this.title,
    required this.emoji,
    required this.lines,
    this.islandId,
  });

  final String id;
  final String title;
  final String emoji;
  final List<RhymeLine> lines;

  /// Tekerlemenin ait olduğu ada (ada penceresinde gösterilir).
  final String? islandId;

  VoiceLine line(int i) => VoiceLine('rhyme_${id}_$i', lines[i].text);
}

abstract final class RhymesData {
  static const all = <Rhyme>[
    Rhyme(
      id: 'ada1',
      islandId: 'island_1',
      title: 'Elif, Be, Te, Se, Cim',
      emoji: '🏖️',
      lines: [
        RhymeLine('Elif, Be, Te, Se, Cim,', arabic: 'ا ب ت ث ج'),
        RhymeLine('Harf adasına geldim!'),
        RhymeLine('Elif dimdik ayakta,', arabic: 'ا'),
        RhymeLine('Be\'nin noktası altta.', arabic: 'ب'),
        RhymeLine('Te\'nin iki noktası üstte,', arabic: 'ت'),
        RhymeLine('Se\'nin üç noktası tepede.', arabic: 'ث'),
        RhymeLine('Cim\'in noktası karnında,', arabic: 'ج'),
        RhymeLine('Hepsi benim aklımda!'),
      ],
    ),
    Rhyme(
      id: 'ada2',
      islandId: 'island_2',
      title: 'Ha, Hı, Dal, Zel, Ra',
      emoji: '🕳️',
      lines: [
        RhymeLine('Ha, Hı, Dal, Zel, Ra,', arabic: 'ح خ د ذ ر'),
        RhymeLine('Haydi dizelim sıra sıra!'),
        RhymeLine('Ha\'nın hiç noktası yok,', arabic: 'ح'),
        RhymeLine('Hı\'nın üstünde bir nokta var.', arabic: 'خ'),
        RhymeLine('Dal küçük bir dağ gibi,', arabic: 'د'),
        RhymeLine('Zel\'in tepesinde bir nokta var.', arabic: 'ذ'),
        RhymeLine('Ra kayar gider aşağı,', arabic: 'ر'),
        RhymeLine('Öğrendim beş harfi!'),
      ],
    ),
    Rhyme(
      id: 'ada3',
      islandId: 'island_3',
      title: 'Ze, Sin, Şın, Sad, Dad',
      emoji: '🌊',
      lines: [
        RhymeLine('Ze, Sin, Şın, Sad, Dad,', arabic: 'ز س ش ص ض'),
        RhymeLine('Dalgalar gelir kat kat!'),
        RhymeLine('Ze, Ra\'ya benzer ama,', arabic: 'ز'),
        RhymeLine('Üstünde bir nokta var.'),
        RhymeLine('Sin\'in üç dişi vardır,', arabic: 'س'),
        RhymeLine('Şın\'ın üç noktası vardır.', arabic: 'ش'),
        RhymeLine('Sad\'ın göbeği yuvarlak,', arabic: 'ص'),
        RhymeLine('Dad\'ın noktası parlak!', arabic: 'ض'),
      ],
    ),
    Rhyme(
      id: 'ada4',
      islandId: 'island_4',
      title: 'Tı, Zı, Ayn, Ğayn, Fe',
      emoji: '🪁',
      lines: [
        RhymeLine('Tı, Zı, Ayn, Ğayn, Fe,', arabic: 'ط ظ ع غ ف'),
        RhymeLine('Rüzgâr eser tepe tepe!'),
        RhymeLine('Tı dimdik bir bayrak gibi,', arabic: 'ط'),
        RhymeLine('Zı\'nın bir noktası üstte.', arabic: 'ظ'),
        RhymeLine('Ayn\'ın ağzı açık durur,', arabic: 'ع'),
        RhymeLine('Ğayn\'ın noktası tepede durur.', arabic: 'غ'),
        RhymeLine('Fe\'nin başında bir nokta,', arabic: 'ف'),
        RhymeLine('Haydi söyle, durma durma!'),
      ],
    ),
    Rhyme(
      id: 'ada5',
      islandId: 'island_5',
      title: 'Kaf, Kef, Lam, Mim, Nun',
      emoji: '🌴',
      lines: [
        RhymeLine('Kaf, Kef, Lam, Mim, Nun,', arabic: 'ق ك ل م ن'),
        RhymeLine('Hazineyi bul, oyna oyun!'),
        RhymeLine('Kaf\'ın iki noktası üstte,', arabic: 'ق'),
        RhymeLine('Kef\'in içinde küçük bir şapka.', arabic: 'ك'),
        RhymeLine('Lam uzun boylu bir çengel,', arabic: 'ل'),
        RhymeLine('Mim yuvarlak, minik bir top.', arabic: 'م'),
        RhymeLine('Nun\'un tek noktası üstte,', arabic: 'ن'),
        RhymeLine('Hazine artık elimde!'),
      ],
    ),
    Rhyme(
      id: 'ada6',
      islandId: 'island_6',
      title: 'Vav, He, Lamelif, Hemze, Ye',
      emoji: '⛵',
      lines: [
        RhymeLine('Vav, He, Lamelif, Hemze, Ye,', arabic: 'و ه لا ء ي'),
        RhymeLine('Zirveye çıktım işte!'),
        RhymeLine('Vav\'ın başı yuvarlak,', arabic: 'و'),
        RhymeLine('He\'nin yüzü güler bak.', arabic: 'ه'),
        RhymeLine('Lamelif iki harf birden,', arabic: 'لا'),
        RhymeLine('Hemze küçücük bir işaret.', arabic: 'ء'),
        RhymeLine('Ye\'nin altında iki nokta,', arabic: 'ي'),
        RhymeLine('Bütün harfler tamam artık!'),
      ],
    ),
    Rhyme(
      id: 'ezgi',
      title: 'Elif Üstün E (Hareke Ezgisi)',
      emoji: '🎶',
      islandId: 'island_7',
      lines: [
        RhymeLine(
          'Elif üstün E, Elif esre İ, Elif ötre U.',
          arabic: 'اَ اِ اُ',
        ),
        RhymeLine('Be üstün Be, Be esre Bi, Be ötre Bu.', arabic: 'بَ بِ بُ'),
        RhymeLine('Te üstün Te, Te esre Ti, Te ötre Tu.', arabic: 'تَ تِ تُ'),
        RhymeLine('Se üstün Se, Se esre Si, Se ötre Su.', arabic: 'ثَ ثِ ثُ'),
        RhymeLine(
          'Cim üstün Ce, Cim esre Ci, Cim ötre Cu.',
          arabic: 'جَ جِ جُ',
        ),
        RhymeLine('Harekeler harfe ses verir,'),
        RhymeLine('Okudukça dilim tatlanır!'),
      ],
    ),
    Rhyme(
      id: 'tenvin',
      islandId: 'island_13',
      title: 'İki Üstün, İki Esre, İki Ötre',
      emoji: '🦋',
      lines: [
        RhymeLine('İki üstün "en" der,', arabic: 'ـً'),
        RhymeLine('Be iki üstün: Ben!', arabic: 'بً'),
        RhymeLine('İki esre "in" der,', arabic: 'ـٍ'),
        RhymeLine('Be iki esre: Bin!', arabic: 'بٍ'),
        RhymeLine('İki ötre "un" der,', arabic: 'ـٌ'),
        RhymeLine('Be iki ötre: Bun!', arabic: 'بٌ'),
        RhymeLine('Ben, Bin, Bun, tenvin,', arabic: 'بً بٍ بٌ'),
        RhymeLine('Öğrendim ben, sen de dinle!'),
      ],
    ),
    Rhyme(
      id: 'cezm',
      islandId: 'island_8',
      title: 'Cezm Durdurur, Şedde İkiler',
      emoji: '🐿️',
      lines: [
        RhymeLine('Cezm gelince harf durur,', arabic: 'ـْ'),
        RhymeLine('Elif üstün Be cezm: Eb olur.', arabic: 'اَبْ'),
        RhymeLine('Şedde gelince harf ikiz olur,', arabic: 'ـّ'),
        RhymeLine('Re üstün Be şedde üstün: Rabbe olur.', arabic: 'رَبَّ'),
        RhymeLine('Dur dediğinde dururum,'),
        RhymeLine('İkiz dediğinde basarım!'),
      ],
    ),
    Rhyme(
      id: 'med',
      islandId: 'island_9',
      title: 'Uzat, Uzat, Güzel Uzat',
      emoji: '🎈',
      lines: [
        RhymeLine('Elif gelir uzatır,', arabic: 'ا'),
        RhymeLine('Bâ, Bâ, Bâ diye uzatır.', arabic: 'بَا'),
        RhymeLine('Ye gelir uzatır,', arabic: 'ي'),
        RhymeLine('Bî, Bî, Bî diye uzatır.', arabic: 'بِي'),
        RhymeLine('Vav gelir uzatır,', arabic: 'و'),
        RhymeLine('Bû, Bû, Bû diye uzatır.', arabic: 'بُو'),
        RhymeLine('Kısa okuma, uzun oku,'),
        RhymeLine('Kur\'an\'ı güzel oku!'),
      ],
    ),
  ];

  static Rhyme byId(String id) => all.firstWhere((r) => r.id == id);

  static Rhyme? forIsland(String islandId) {
    for (final r in all) {
      if (r.islandId == islandId) return r;
    }
    return null;
  }

  /// Ses üretim betiği için bütün dizeler.
  static Iterable<VoiceLine> get voiceLines sync* {
    for (final r in all) {
      for (var i = 0; i < r.lines.length; i++) {
        yield r.line(i);
      }
    }
  }
}
