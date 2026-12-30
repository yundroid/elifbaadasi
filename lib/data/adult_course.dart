import '../models/lesson_unit_model.dart';
import 'curriculum_data.dart';

/// Yetişkin modu için harf bilgisi: Diyanet Kur'an Elifbası sırasıyla,
/// hiç okumamış birinin anlayacağı sade açıklamalar.
class AdultLetterInfo {
  const AdultLetterInfo({
    required this.say,
    required this.how,
    required this.readings,
    this.thick = false,
  });

  /// Türkçedeki yakın ses (ör. "b", "peltek s").
  final String say;

  /// Sesin nasıl çıkarıldığı (mahreç), sade bir cümleyle.
  final String how;

  /// Üstün, esre, ötre ile okunuşu (ör. Be, Bi, Bu).
  final (String, String, String) readings;

  /// Kalın harf mi? Kalın harfler üstünle "a", esreyle "ı" okunur.
  final bool thick;
}

abstract final class AdultCourse {
  static const letterInfo = <String, AdultLetterInfo>{
    'elif': AdultLetterInfo(
      say: 'kendi sesi yok',
      how:
          'Elifin kendi sesi yoktur; üzerindeki ya da altındaki harekeye göre '
          'okunur. Uzatma (med) harfi olarak da kullanılır.',
      readings: ('E', 'İ', 'U'),
    ),
    'be': AdultLetterInfo(
      say: 'b',
      how: 'Dudaklar kapanıp açılarak okunur; Türkçedeki "b" gibidir.',
      readings: ('Be', 'Bi', 'Bu'),
    ),
    'te': AdultLetterInfo(
      say: 't',
      how: 'Dil ucu üst ön dişlerin dibine değer; Türkçedeki "t" gibidir.',
      readings: ('Te', 'Ti', 'Tu'),
    ),
    'se': AdultLetterInfo(
      say: 'peltek s',
      how:
          'Dil ucu üst ön dişlerin uçlarına hafifçe değer; peltek bir "s" '
          'sesidir (İngilizcedeki "think" gibi).',
      readings: ('Se', 'Si', 'Su'),
    ),
    'cim': AdultLetterInfo(
      say: 'c',
      how: 'Dilin ortası damağa değer; Türkçedeki "c" gibidir.',
      readings: ('Ce', 'Ci', 'Cu'),
    ),
    'ha': AdultLetterInfo(
      say: 'yumuşak h',
      how:
          'Boğazın ortasından, hırıltısız ve yumuşak çıkan bir "h" sesidir. '
          'Sıcak cama nefes verir gibi.',
      readings: ('Ha', 'Hi', 'Hu'),
    ),
    'hi': AdultLetterInfo(
      say: 'hırıltılı h',
      how: 'Boğazın en üstünden, hafif hırıltıyla çıkan kalın bir "h" sesidir.',
      readings: ('Ha', 'Hı', 'Hu'),
      thick: true,
    ),
    'dal': AdultLetterInfo(
      say: 'd',
      how: 'Dil ucu üst ön dişlerin dibine değer; Türkçedeki "d" gibidir.',
      readings: ('De', 'Di', 'Du'),
    ),
    'zel': AdultLetterInfo(
      say: 'peltek z',
      how:
          'Dil ucu üst ön dişlerin uçlarına değer; peltek bir "z" sesidir '
          '(İngilizcedeki "this" gibi).',
      readings: ('Ze', 'Zi', 'Zu'),
    ),
    'ra': AdultLetterInfo(
      say: 'r',
      how:
          'Dil ucu damağa değer. Üstün ve ötre ile kalın, esre ile ince '
          'okunur.',
      readings: ('Ra', 'Ri', 'Ru'),
    ),
    'ze': AdultLetterInfo(
      say: 'z',
      how: 'Türkçedeki "z" gibidir.',
      readings: ('Ze', 'Zi', 'Zu'),
    ),
    'sin': AdultLetterInfo(
      say: 's',
      how: 'Türkçedeki ince "s" gibidir.',
      readings: ('Se', 'Si', 'Su'),
    ),
    'sin2': AdultLetterInfo(
      say: 'ş',
      how: 'Türkçedeki "ş" gibidir.',
      readings: ('Şe', 'Şi', 'Şu'),
    ),
    'sad': AdultLetterInfo(
      say: 'kalın s',
      how:
          'Dilin arkası yükselir, ağız dolgun açılır; kalın ve tok bir "s" '
          'sesidir.',
      readings: ('Sa', 'Sı', 'Su'),
      thick: true,
    ),
    'dad': AdultLetterInfo(
      say: 'kalın d',
      how:
          'Dilin yan kenarı üst azı dişlerine dayanır; kalın ve tok bir "d" '
          'sesidir.',
      readings: ('Da', 'Dı', 'Du'),
      thick: true,
    ),
    'ti': AdultLetterInfo(
      say: 'kalın t',
      how: 'Dil ucu ön dişlerin dibine güçlüce değer; kalın bir "t" sesidir.',
      readings: ('Ta', 'Tı', 'Tu'),
      thick: true,
    ),
    'zi': AdultLetterInfo(
      say: 'kalın peltek z',
      how: 'Zel gibi dil ucu dişlerin ucuna değer ama kalın ve dolgun okunur.',
      readings: ('Za', 'Zı', 'Zu'),
      thick: true,
    ),
    'ayn': AdultLetterInfo(
      say: 'boğaz sesi',
      how:
          'Boğazın ortasından, boğaz hafifçe sıkılarak çıkan bir sestir; '
          'Türkçede karşılığı yoktur. Dinleyip taklit etmek en iyisidir.',
      readings: ('A', 'İ', 'U'),
    ),
    'gayn': AdultLetterInfo(
      say: 'kalın ğ',
      how:
          'Boğazın üst kısmından, gargara yapar gibi çıkan kalın bir "ğ" '
          'sesidir.',
      readings: ('Ğa', 'Ğı', 'Ğu'),
      thick: true,
    ),
    'fe': AdultLetterInfo(
      say: 'f',
      how: 'Üst dişler alt dudağın içine değer; Türkçedeki "f" gibidir.',
      readings: ('Fe', 'Fi', 'Fu'),
    ),
    'kaf': AdultLetterInfo(
      say: 'kalın k',
      how:
          'Dilin en arkası küçük dile değer; boğaza yakın, kalın bir "k" '
          'sesidir.',
      readings: ('Ka', 'Kı', 'Ku'),
      thick: true,
    ),
    'kef': AdultLetterInfo(
      say: 'ince k',
      how: 'Dilin arkası damağa değer; Türkçedeki ince "k" gibidir.',
      readings: ('Ke', 'Ki', 'Ku'),
    ),
    'lam': AdultLetterInfo(
      say: 'l',
      how: 'Dil ucu damağa değer; Türkçedeki "l" gibidir.',
      readings: ('Le', 'Li', 'Lu'),
    ),
    'mim': AdultLetterInfo(
      say: 'm',
      how: 'Dudaklar kapanarak okunur; Türkçedeki "m" gibidir.',
      readings: ('Me', 'Mi', 'Mu'),
    ),
    'nun': AdultLetterInfo(
      say: 'n',
      how: 'Dil ucu damağa değer; Türkçedeki "n" gibidir.',
      readings: ('Ne', 'Ni', 'Nu'),
    ),
    'vav': AdultLetterInfo(
      say: 'v / w',
      how:
          'Dudaklar yuvarlanır, dişler değmez; "v" ile İngilizcedeki "w" '
          'arası bir sestir. Uzatma (med) harfi olarak da kullanılır.',
      readings: ('Ve', 'Vi', 'Vu'),
    ),
    'he': AdultLetterInfo(
      say: 'h',
      how: 'Göğsün derininden gelen yumuşak bir "h"; Türkçedeki "h" gibidir.',
      readings: ('He', 'Hi', 'Hu'),
    ),
    'lamelif': AdultLetterInfo(
      say: 'lâ',
      how:
          'Ayrı bir harf değildir: lam ile elifin birleşik yazılışıdır ve '
          '"lâ" diye uzatılarak okunur.',
      readings: ('Lâ', 'Lâ', 'Lâ'),
    ),
    'hemze': AdultLetterInfo(
      say: 'kesik e',
      how:
          'Boğazın en derininden, kesik okunan bir sestir. Çoğu zaman bir '
          'elif, vav ya da ye üzerinde yazılır.',
      readings: ('E', 'İ', 'U'),
    ),
    'ye': AdultLetterInfo(
      say: 'y',
      how:
          'Dilin ortası damağa yaklaşır; Türkçedeki "y" gibidir. Uzatma (med) '
          'harfi olarak da kullanılır.',
      readings: ('Ye', 'Yi', 'Yu'),
    ),
  };

  static AdultLetterInfo info(String id) =>
      letterInfo[id] ??
      const AdultLetterInfo(say: '', how: '', readings: ('', '', ''));

  /// Harf bölümleri (Diyanet elifbasındaki sırayla, onar harf).
  static const letterGroups = [
    ['elif', 'be', 'te', 'se', 'cim', 'ha', 'hi', 'dal', 'zel', 'ra'],
    ['ze', 'sin', 'sin2', 'sad', 'dad', 'ti', 'zi', 'ayn', 'gayn', 'fe'],
    ['kaf', 'kef', 'lam', 'mim', 'nun', 'vav', 'he', 'lamelif', 'hemze', 'ye'],
  ];

  /// Diğer harfe bitişmeyen harfler (kendinden sonrakine bağlanmaz).
  static const nonJoining = ['elif', 'dal', 'zel', 'ra', 'ze', 'vav'];

  static const _marks = {'ustun': 'َ', 'esre': 'ِ', 'otre': 'ُ'};

  /// Bir harfin harekeli hecesi (ör. be + üstün = بَ "Be").
  static SyllableExample syllable(LetterModel l, String mark) {
    final info = AdultCourse.info(l.id);
    final reading = switch (mark) {
      'ustun' => info.readings.$1,
      'esre' => info.readings.$2,
      _ => info.readings.$3,
    };
    final base = l.id == 'hemze' ? 'ء' : l.arabic;
    return SyllableExample(
      // Mevcut ses dosyası adlarıyla aynı: be_e (üstün), be_i, be_u.
      id: '${l.id}_${const {'ustun': 'e', 'esre': 'i', 'otre': 'u'}[mark]}',
      arabic: '$base${_marks[mark]}',
      reading: reading,
    );
  }

  /// Harekeli hece tablosu: lamelif hariç bütün harfler.
  static List<SyllableExample> syllables(String mark) => [
    for (final l in CurriculumRepository.letters)
      if (l.id != 'lamelif') syllable(l, mark),
  ];

  static SyllableExample _s(String id, String arabic, String reading) =>
      SyllableExample(id: id, arabic: arabic, reading: reading);

  /// Yalnızca üstün, esre, ötre ile okunan kelimeler (hece hece).
  static final harakatWords = [
    _s('w_ketebe', 'كَتَبَ', 'Ke-te-be · yazdı'),
    _s('w_halaka', 'خَلَقَ', 'Ha-la-ka · yarattı'),
    _s('w_ceale', 'جَعَلَ', 'Ce-a-le · kıldı, yaptı'),
    _s('w_zehebe', 'ذَهَبَ', 'Ze-he-be · gitti'),
    _s('w_fetaha', 'فَتَحَ', 'Fe-te-ha · açtı'),
    _s('w_nasara', 'نَصَرَ', 'Ne-sa-ra · yardım etti'),
    _s('w_sadeka', 'صَدَقَ', 'Sa-de-ka · doğru söyledi'),
    _s('w_vecede', 'وَجَدَ', 'Ve-ce-de · buldu'),
    _s('w_semia', 'سَمِعَ', 'Se-mi-a · işitti'),
    _s('w_alime', 'عَلِمَ', 'A-li-me · bildi'),
    _s('w_kutibe', 'كُتِبَ', 'Ku-ti-be · yazıldı'),
    _s('w_rusulu', 'رُسُلُ', 'Ru-su-lu · elçiler'),
  ];

  /// Cezimli okuma alıştırması.
  static final cezmWords = [
    _s('c_eb', 'اَبْ', 'Eb'),
    _s('c_kul', 'قُلْ', 'Kul · de ki'),
    _s('c_lem', 'لَمْ', 'Lem · değil'),
    _s('c_min', 'مِنْ', 'Min · -den'),
    _s('c_an', 'عَنْ', 'An · hakkında'),
    _s('c_hel', 'هَلْ', 'Hel · mi?'),
    _s('c_kad', 'قَدْ', 'Kad · muhakkak'),
    _s('c_lemyelid', 'لَمْ يَلِدْ', 'Lem ye-lid · doğurmadı'),
  ];

  /// Şeddeli okuma alıştırması.
  static final seddeWords = [
    _s('s_rabbe', 'رَبَّ', 'Rab-be'),
    _s('s_inne', 'اِنَّ', 'İn-ne · şüphesiz'),
    _s('s_summe', 'ثُمَّ', 'Süm-me · sonra'),
    _s('s_hakka', 'حَقَّ', 'Hak-ka · gerçek oldu'),
    _s('s_kulle', 'كُلَّ', 'Kül-le · her'),
    _s('s_ezzine', 'اَلَّذِينَ', 'El-le-zî-ne · o kimseler ki'),
  ];

  /// Tenvinli okuma alıştırması.
  static final tenvinWords = [
    _s('t_ehadun', 'اَحَدٌ', 'E-ha-dun · bir'),
    _s('t_kitaben', 'كِتَابًا', 'Ki-tâ-ben · bir kitap'),
    _s('t_resulin', 'رَسُولٍ', 'Re-sû-lin · bir elçi'),
    _s('t_nurun', 'نُورٌ', 'Nû-run · nur'),
    _s('t_semaen', 'سَمَاءً', 'Se-mâ-en · gök'),
  ];

  /// Uzatmalı (med) okuma alıştırması.
  static final medWords = [
    _s('m_kale', 'قَالَ', 'Kâ-le · dedi'),
    _s('m_kile', 'قِيلَ', 'Kî-le · denildi'),
    _s('m_yekulu', 'يَقُولُ', 'Ye-kû-lu · diyor'),
    _s('m_nurun', 'نُورُ', 'Nû-ru · nur'),
    _s('m_fiha', 'فِيهَا', 'Fî-hâ · onda'),
    _s('m_rahim', 'رَحِيمِ', 'Ra-hî-mi · merhametli'),
  ];
}
