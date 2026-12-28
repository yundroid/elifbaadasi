import '../models/island_model.dart';
import '../models/lesson_unit_model.dart';
import '../models/user_progress_model.dart';
import 'curriculum_data.dart';
import 'rhymes_data.dart';

/// Bilge Baykuş'un söylediği tek bir cümle.
///
/// [key] ses dosyasının adıdır: `assets/audio/guide/<key>.mp3`. Dosya varsa
/// o çalınır, yoksa [text] cihazın Türkçe TTS motoruyla okunur. Aynı anahtar
/// her zaman aynı metni taşır; böylece kayıtlı ses ile ekrandaki yazı uyuşur.
class VoiceLine {
  const VoiceLine(this.key, this.text);
  final String key;
  final String text;
}

/// Uygulamadaki bütün baykuş cümleleri. Ekranlar metinleri buradan alır;
/// `tool/voice/voice_manifest.json` da bu listeden üretilir.
abstract final class VoiceLines {
  // --- Karşılama --------------------------------------------------------------

  static const onboarding = [
    VoiceLine(
      'onboarding_0',
      'Merhaba! Ben Bilge Baykuş. Elif-Ba Adası’na hoş geldin!',
    ),
    VoiceLine('onboarding_1', 'Seninle birlikte keşfe çıkacak kaşifi seç!'),
    VoiceLine('onboarding_2', 'Kaç yaşındasın? Sana uygun macerayı seçelim.'),
  ];

  // --- Harita -----------------------------------------------------------------

  static const mapIntro = VoiceLine(
    'map_intro',
    'Bir adaya dokun ve keşfe başla!',
  );

  static const comingSoon = VoiceLine(
    'coming_soon',
    'Bu ada yapım aşamasında. Çok yakında açılacak, sürprizler seni bekliyor!',
  );

  static VoiceLine mapLocked(IslandModel island) => VoiceLine(
    'map_locked_${island.id}',
    '${island.title} henüz sisli. Önceki adayı tamamla, köprü açılsın!',
  );

  // --- Harf dersi -------------------------------------------------------------

  static VoiceLine lessonStep(
    LetterModel l,
    int step,
  ) => VoiceLine('lesson_${l.id}_$step', switch (step) {
    0 => 'Bu harfin adı ${l.name}. Harfe dokun, sesini dinle!',
    1 =>
      'Şimdi parmağınla ${l.name} harfini çiz. Yeşil noktadan başla, okları takip et!',
    2 =>
      l.hasDots
          ? '${l.name} harfinin noktaları nerede? Noktaları doğru yere sürükle!'
          : '${l.name} harfini kendi gölgesine sürükle!',
    _ => 'Hangisi ${l.name}? Doğru taşa dokun!',
  });

  // --- Mini oyunlar -----------------------------------------------------------

  static const gamesIntro = VoiceLine(
    'games_intro',
    'Köprüyü açmak için istediğin üç oyunu bitir!',
  );
  static const gamesDone = VoiceLine(
    'games_done',
    'Tebrikler! Bu adanın köprüsünü açtın. İstersen tekrar oyna!',
  );
  static const balloonsIntro = VoiceLine(
    'balloons_intro',
    'Duyduğun harfin balonunu patlat!',
  );
  static const matchIntro = VoiceLine(
    'match_intro',
    'Aynı şekerden üç tanesini yan yana getir ve patlat! Yukarıdaki harfi topla.',
  );
  static const raceIntro = VoiceLine(
    'race_intro',
    'Arabana bin! Duyduğun harfe doğru sür, yanlış levhalardan kaç.',
  );
  static const moleIntro = VoiceLine(
    'mole_intro',
    'Köstebekler harf tabelasıyla çıkıyor! Duyduğun harfi tutana hemen vur.',
  );

  static const wheelIntro = VoiceLine(
    'wheel_intro',
    'Çarkı çevir! Gelen görevi yap, puanları topla. Hediye ve çift puan dilimleri sürpriz!',
  );

  static const rhymesIntro = VoiceLine(
    'rhymes_intro',
    'Tekerleme vakti! Önce dinle, sonra benimle birlikte tekrar et.',
  );

  static const rhymesYourTurn = VoiceLine(
    'rhymes_your_turn',
    'Şimdi sen söyle!',
  );

  static const fishIntro = VoiceLine(
    'fish_intro',
    'Balıklar harf taşıyor! Duyduğun sesi taşıyan balığı yakala.',
  );

  static VoiceLine dotHunter(LetterModel l) => VoiceLine(
    'dots_${l.id}',
    l.hasDots
        ? '${l.name} harfini yap! Kaç nokta, nereye?'
        : '${l.name} harfini yap! Dikkat, bu harfin noktası yok!',
  );

  static VoiceLine memoryIntro(AgeMode mode) => mode == AgeMode.big
      ? const VoiceLine(
          'memory_intro_big',
          'Harfi ve adını eşleştir! Kartlar açılınca sesini dinle.',
        )
      : const VoiceLine(
          'memory_intro_little',
          'Kartları çevir, aynı harfleri bul!',
        );

  static const marksIntro = VoiceLine(
    'marks_intro',
    'Heceyi dinle! Doğru işareti harfin üstüne sürükle.',
  );
  static const missingIntro = VoiceLine(
    'missing_intro',
    'Kelimeyi dinle! Eksik parçayı bul ve boşluğa koy.',
  );
  static const funfairIntro = VoiceLine(
    'funfair_intro',
    'Eğlence Adası’na hoş geldin! Öğrendiğin her şeyle oynamaya hazır mısın?',
  );
  static const quizIntro = VoiceLine(
    'quiz_intro',
    'Büyük yarışma başlıyor! Üç canın var, dikkatli ol!',
  );
  static const quizHearLetter = VoiceLine(
    'quiz_hear_letter',
    'Dinle! Hangi harf?',
  );
  static const quizHearSyllable = VoiceLine(
    'quiz_hear_syllable',
    'Dinle! Hangi hece?',
  );
  static const quizHearWord = VoiceLine(
    'quiz_hear_word',
    'Dinle! Hangi kelime?',
  );
  static const quizSedde = VoiceLine('quiz_sedde', 'Hangisinde şedde var?');
  static const quizTenvin = VoiceLine(
    'quiz_tenvin',
    'Hangisinde tenvin var? İki hareke ara!',
  );
  static const quizCezm = VoiceLine('quiz_cezm', 'Hangisinde cezm var?');
  static const quizMed = VoiceLine('quiz_med', 'Hangisi uzatılarak okunur?');
  static VoiceLine quizNameLetter(LetterModel l) =>
      VoiceLine('quiz_name_${l.id}', 'Hangisi ${l.name} harfi?');
  static const quizOutOfLives = VoiceLine(
    'quiz_out_of_lives',
    'Canların bitti ama sorun değil! Haydi bir daha deneyelim.',
  );

  // --- Harekeler --------------------------------------------------------------

  /// [page] kavram sayısına eşitse alıştırma sayfasıdır.
  static VoiceLine harakatPage(HarakatLessonData lesson, int page) {
    final key = '${lesson.id}_page_$page';
    if (page >= lesson.concepts.length) {
      return VoiceLine(key, 'Şimdi dinle ve doğru heceyi seç!');
    }
    final c = lesson.concepts[page];
    return VoiceLine(
      key,
      page == 0
          ? '${lesson.intro} Bu ${c.name}. ${c.description}'
          : 'Bu ${c.name}. ${c.description}',
    );
  }

  // --- Kelimeler --------------------------------------------------------------

  static const wordsIntro = VoiceLine(
    'words_intro',
    'Harf parçalarını sağdan sola doğru kutulara yerleştir!',
  );

  static VoiceLine wordMeaning(WordModel w) =>
      VoiceLine('word_${w.id}_meaning', '${w.reading}! Anlamı: ${w.meaning}.');

  // --- Hepsi ------------------------------------------------------------------

  /// Ses üretimi için tüm cümleler (anahtarlar benzersizdir).
  static List<VoiceLine> all() => [
    ...onboarding,
    mapIntro,
    // İlk ada hiç kilitli olmaz.
    for (final i in CurriculumRepository.islands.skip(1)) mapLocked(i),
    comingSoon,
    for (final l in CurriculumRepository.letters)
      for (var s = 0; s < 4; s++) lessonStep(l, s),
    gamesIntro,
    gamesDone,
    balloonsIntro,
    fishIntro,
    moleIntro,
    wheelIntro,
    rhymesIntro,
    rhymesYourTurn,
    ...RhymesData.voiceLines,
    matchIntro,
    raceIntro,
    for (final l in CurriculumRepository.letters)
      if (l.dotlessBody != null) dotHunter(l),
    for (final m in AgeMode.values) memoryIntro(m),
    marksIntro,
    missingIntro,
    funfairIntro,
    quizIntro,
    quizHearLetter,
    quizHearSyllable,
    quizHearWord,
    quizSedde,
    quizTenvin,
    quizCezm,
    quizMed,
    for (final l in CurriculumRepository.letters) quizNameLetter(l),
    quizOutOfLives,
    for (final h in CurriculumRepository.harakatLessons)
      for (var p = 0; p <= h.concepts.length; p++) harakatPage(h, p),
    wordsIntro,
    for (final w in CurriculumRepository.words) wordMeaning(w),
  ];
}
