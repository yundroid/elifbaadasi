import 'letter_stories.dart';

import 'dart:math' as math;

import '../models/island_model.dart';
import '../models/lesson_unit_model.dart';
import '../models/user_progress_model.dart';
import 'curriculum_data.dart';

/// Bilge Baykuş'un söylediği tek bir cümle.
///
/// [key] ses dosyasının adıdır: `assets/audio/guide/<key>.mp3`. Dosya varsa
/// o çalınır, yoksa [text] cihazın Türkçe TTS motoruyla okunur. Aynı anahtar
/// her zaman aynı metni taşır; böylece kayıtlı ses ile ekrandaki yazı uyuşur.
class VoiceLine {
  const VoiceLine(this.key, this.text, {this.fallbackKey});

  /// Çocuğun adını içeren, kaydı olmayan cümle: cihazın Türkçe sesiyle
  /// okunur; cihazda Türkçe ses yoksa [fallbackKey] kaydı çalınır.
  const VoiceLine.personal(this.text, {required String this.fallbackKey})
    : key = '';

  final String key;
  final String text;
  final String? fallbackKey;
}

/// Uygulamadaki bütün baykuş cümleleri. Ekranlar metinleri buradan alır;
/// `tool/voice/voice_manifest.json` da bu listeden üretilir.
abstract final class VoiceLines {
  // --- Karşılama --------------------------------------------------------------

  static const onboarding = [
    VoiceLine(
      'onboarding_0',
      'Elif-Ba Adası’na hoş geldin! Kim öğrenecek? Minik Kaşif, Usta Kaşif ya da Yetişkin girişinden birini seç.',
    ),
    VoiceLine('onboarding_1', 'Seninle birlikte keşfe çıkacak kaşifi seç!'),
    VoiceLine('onboarding_2', 'Kim öğrenecek? Kendine uygun girişi seç.'),
  ];

  static const askName = VoiceLine(
    'ask_name',
    'Senin adın ne? Adını yaz, ben de seni adınla çağırayım.',
  );

  static const adultAskName = VoiceLine(
    'adult_ask_name',
    'Adınızı yazın, size adınızla hitap edeyim.',
  );

  // --- Kişisel karşılama ve övgüler -------------------------------------------

  static const welcomeFirst = VoiceLine(
    'welcome_first',
    'Merhaba! Nasılsın? Bugün seninle Kur’an-ı Kerim’in harflerini öğrenmeye başlayacağız. Haydi ilk adaya dokun!',
  );

  static const welcomeBack = VoiceLine(
    'welcome_back',
    'Tekrar hoş geldin! Seninle çok iyi ilerliyoruz. Haydi kaldığımız yerden devam edelim!',
  );

  static const praiseGeneric = VoiceLine(
    'praise_generic',
    'Aferin sana! Çok iyi gidiyorsun.',
  );

  /// Harita açılınca baykuşun karşılaması: adıyla selamlar, kaldığı yeri
  /// hatırlatır ve cesaret verir.
  static VoiceLine greeting(
    UserProgress p, {
    DateTime? previousVisit,
    math.Random? random,
  }) {
    final rnd = random ?? math.Random();
    final name = p.callName;
    if (p.totalStars == 0) {
      return VoiceLine.personal(
        'Merhaba $name! Ben ${p.guideName()}. Nasılsın? Bugün seninle '
        'Kur’an-ı Kerim’in harflerini öğrenmeye başlayacağız. '
        'Haydi ilk adaya dokun!',
        fallbackKey: welcomeFirst.key,
      );
    }
    final missed =
        previousVisit != null &&
        DateTime.now().difference(previousVisit) > const Duration(hours: 20);
    final hello = missed
        ? 'Merhaba $name, hoş geldin! Seni çok özledim. Nasılsın?'
        : 'Merhaba $name, nasılsın?';
    final resume = resumePoint(p);
    final where = resume == null
        ? 'Bütün adaları bitirdin! Eğlence Adası’nda oyunlarla tekrar yapalım.'
        : 'Bugün seninle Kur’an-ı Kerim’i öğrenmeye devam edeceğiz. '
              'Kaldığımız yer: $resume.';
    const cheers = [
      'Seninle çok iyi ilerliyoruz!',
      'Çok güzel işler çıkarıyorsun!',
      'Seninle gurur duyuyorum!',
      'Maşallah, harika gidiyorsun!',
      'Her gün biraz daha iyi oluyorsun!',
    ];
    return VoiceLine.personal(
      '$hello $where ${cheers[rnd.nextInt(cheers.length)]}',
      fallbackKey: welcomeBack.key,
    );
  }

  /// Sıradaki ders: ilk bitmemiş adadaki ilk bitmemiş birim.
  static String? resumePoint(UserProgress p) {
    for (final island in CurriculumRepository.islands) {
      if (island.section == IslandSection.funfair) continue;
      for (final u in island.unitIds) {
        if (p.starsFor(u) > 0) continue;
        switch (island.section) {
          case IslandSection.letters:
            final l = CurriculumRepository.tryLetter(u);
            if (l != null) return '${l.name} harfi';
          case IslandSection.harakat:
            return '${CurriculumRepository.harakatLessonForIsland(island.id).title} dersi';
          case IslandSection.words:
            return island.title;
          case IslandSection.surahs:
            return CurriculumRepository.surah(u).title;
          case IslandSection.funfair:
            break;
        }
      }
    }
    return null;
  }

  /// Ders ve seviye sonunda adıyla övgü.
  static VoiceLine praise(UserProgress p, {math.Random? random}) {
    final rnd = random ?? math.Random();
    final n = p.callName;
    final lines = [
      'Aferin $n! Çok iyi gidiyorsun.',
      'Maşallah $n, harika iş çıkardın!',
      'Bravo $n! Seninle gurur duyuyorum.',
      'Süpersin $n! Her gün daha iyi oluyorsun.',
      'Çok güzel $n! Seninle çok iyi ilerliyoruz.',
    ];
    return VoiceLine.personal(
      lines[rnd.nextInt(lines.length)],
      fallbackKey: praiseGeneric.key,
    );
  }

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

  /// Harf çizgi filminde harfin kendini tanıtması.
  static VoiceLine letterCartoon(LetterModel l) =>
      VoiceLine('cartoon_${l.id}', LetterStories.of(l));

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

  // --- Sesli okuma kontrolü --------------------------------------------------

  static const readIntro = VoiceLine(
    'read_intro',
    'Mikrofona dokun ve ayeti yüksek sesle oku. Ben seni dinliyorum!',
  );
  static const readPerfect = VoiceLine(
    'read_perfect',
    'Maşallah! Bütün kelimeleri doğru okudun.',
  );
  static const readRetry = VoiceLine(
    'read_retry',
    'Kırmızı kelimelere bir daha bakalım. Önce doğrusunu dinle, sonra tekrar oku.',
  );
  static const readMissing = VoiceLine(
    'read_missing',
    'Bazı kelimeleri duyamadım. Biraz daha yüksek sesle ve yavaş okur musun?',
  );
  static const readUnclear = VoiceLine(
    'read_unclear',
    'Sesini duydum ama kelimeleri çıkaramadım. Biraz daha yavaş ve tane tane okur musun?',
  );

  static const readNothing = VoiceLine(
    'read_nothing',
    'Seni duyamadım. Telefonu biraz yaklaştırıp bir daha dener misin?',
  );

  // --- Hepsi ------------------------------------------------------------------

  /// Ses üretimi için tüm cümleler (anahtarlar benzersizdir).
  static List<VoiceLine> all() => [
    ...onboarding,
    askName,
    adultAskName,
    welcomeFirst,
    welcomeBack,
    praiseGeneric,
    readIntro,
    readPerfect,
    readRetry,
    readMissing,
    readNothing,
    readUnclear,
    mapIntro,
    // İlk ada hiç kilitli olmaz.
    for (final i in CurriculumRepository.islands.skip(1)) mapLocked(i),
    comingSoon,
    for (final l in CurriculumRepository.letters)
      for (var s = 0; s < 4; s++) lessonStep(l, s),
    for (final l in CurriculumRepository.letters) letterCartoon(l),
    gamesIntro,
    gamesDone,
    balloonsIntro,
    fishIntro,
    moleIntro,
    wheelIntro,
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
