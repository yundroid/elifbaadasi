import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/services/audio_service.dart';
import '../../data/adult_course.dart';
import '../../data/curriculum_data.dart';
import '../../models/lesson_unit_model.dart';
import '../../models/user_progress_model.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/guide_characters.dart';
import '../../shared/widgets/quick_settings.dart';
import '../mini_games/grand_quiz_game.dart';

// Yetişkin modu: oyunsuz, sade ve hızlı. Her bölüm birkaç sayfalık anlatım
// ve sonunda kısa bir sınavdır.

const _ink = Color(0xFF1E293B);
const _muted = Color(0xFF64748B);
const _bg = Color(0xFFF1F5F9);

/// Bir yetişkin bölümü.
class AdultChapter {
  const AdultChapter({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.color,
    this.section = '',
    this.quizKinds = const [],
    this.harakatLessonId,
    this.quizCount = 8,
    this.hasQuiz = true,
    this.letterIds,
    this.syllableMarks,
  });

  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  final Color color;

  /// Ana sayfadaki bölüm başlığı (ör. "Harfleri Tanıyalım").
  final String section;
  final List<QuizKind> quizKinds;
  final String? harakatLessonId;
  final int quizCount;

  /// Sınavı olmayan anlatım bölümü: son sayfada "Bölümü Tamamla".
  final bool hasQuiz;

  /// Sınavın sorulacağı harfler (verilmezse hepsi).
  final List<String>? letterIds;

  /// Sınavın sorulacağı hece harekeleri: ustun, esre, otre.
  final List<String>? syllableMarks;

  String get unitId => 'adult_$id';

  List<LetterModel>? get letterPool => letterIds
      ?.map(CurriculumRepository.letter)
      .where((l) => l.id != 'lamelif')
      .toList();

  List<SyllableExample>? get syllablePool => syllableMarks == null
      ? null
      : [for (final m in syllableMarks!) ...AdultCourse.syllables(m)];
}

const _sStart = 'Başlarken';
const _sLetters = 'Harfleri Tanıyalım';
const _sMarks = 'Harekeler';
const _sReading = 'Okumaya Geçiş';
const _sQuran = 'Kur’an’a Hazırlık';

const adultChapters = [
  AdultChapter(
    id: 'giris',
    section: _sStart,
    title: 'Nasıl Öğreneceğiz?',
    subtitle: 'Kur’an alfabesi, sağdan sola okuma, çalışma yöntemi',
    emoji: '🌱',
    color: Color(0xFF0891B2),
    hasQuiz: false,
  ),
  AdultChapter(
    id: 'harfler1',
    section: _sLetters,
    title: 'Harfler 1: Elif – Ra',
    subtitle: 'İlk 10 harf, tek tek: adı, sesi, yazılışı',
    emoji: 'ا ب ت',
    color: Color(0xFF2563EB),
    quizKinds: [QuizKind.hearLetter, QuizKind.nameLetter],
    letterIds: [
      'elif', 'be', 'te', 'se', 'cim', 'ha', 'hi', 'dal', 'zel', 'ra', //
    ],
  ),
  AdultChapter(
    id: 'harfler2',
    section: _sLetters,
    title: 'Harfler 2: Ze – Fe',
    subtitle: 'Kalın harfler ve boğaz harfleri',
    emoji: 'ص ض ط',
    color: Color(0xFF7C3AED),
    quizKinds: [QuizKind.hearLetter, QuizKind.nameLetter],
    letterIds: [
      'ze', 'sin', 'sin2', 'sad', 'dad', 'ti', 'zi', 'ayn', 'gayn', 'fe', //
    ],
  ),
  AdultChapter(
    id: 'harfler3',
    section: _sLetters,
    title: 'Harfler 3: Kaf – Ye',
    subtitle: 'Son harfler, lamelif ve hemze',
    emoji: 'ق ك ل',
    color: Color(0xFFDB2777),
    quizKinds: [QuizKind.hearLetter, QuizKind.nameLetter],
    letterIds: [
      'kaf', 'kef', 'lam', 'mim', 'nun', 'vav', 'he', 'lamelif', 'hemze',
      'ye', //
    ],
  ),
  AdultChapter(
    id: 'yazilis',
    section: _sLetters,
    title: 'Harflerin Bitişmesi',
    subtitle: 'Başta, ortada, sonda yazılış; bitişmeyen harfler',
    emoji: 'كتب',
    color: Color(0xFF0D9488),
    hasQuiz: false,
  ),
  AdultChapter(
    id: 'ustun',
    section: _sMarks,
    title: 'Üstün',
    subtitle: 'Harfin üstündeki eğik çizgi: e / a sesi',
    emoji: 'بَ',
    color: Color(0xFF16A34A),
    quizKinds: [QuizKind.hearSyllable],
    syllableMarks: ['ustun'],
  ),
  AdultChapter(
    id: 'esre',
    section: _sMarks,
    title: 'Esre',
    subtitle: 'Harfin altındaki eğik çizgi: i / ı sesi',
    emoji: 'بِ',
    color: Color(0xFFEA580C),
    quizKinds: [QuizKind.hearSyllable],
    syllableMarks: ['esre'],
  ),
  AdultChapter(
    id: 'otre',
    section: _sMarks,
    title: 'Ötre',
    subtitle: 'Harfin üstündeki küçük vav: u sesi',
    emoji: 'بُ',
    color: Color(0xFF9333EA),
    quizKinds: [QuizKind.hearSyllable],
    syllableMarks: ['otre'],
  ),
  AdultChapter(
    id: 'hece',
    section: _sReading,
    title: 'Hece Hece Okuma',
    subtitle: 'Üç harekeyi birlikte okuyup ilk kelimelere geçiş',
    emoji: 'كَتَبَ',
    color: Color(0xFF2563EB),
    quizKinds: [QuizKind.hearSyllable],
    syllableMarks: ['ustun', 'esre', 'otre'],
  ),
  AdultChapter(
    id: 'cezm',
    section: _sReading,
    title: 'Cezm',
    subtitle: 'Harekesiz (sessiz) harf',
    emoji: 'قُلْ',
    color: Color(0xFF0891B2),
    harakatLessonId: 'harakat_8',
    quizKinds: [QuizKind.cezm],
  ),
  AdultChapter(
    id: 'sedde',
    section: _sReading,
    title: 'Şedde',
    subtitle: 'İki kez okunan harf',
    emoji: 'رَبَّ',
    color: Color(0xFFDC2626),
    harakatLessonId: 'harakat_8',
    quizKinds: [QuizKind.sedde],
  ),
  AdultChapter(
    id: 'tenvin',
    section: _sReading,
    title: 'Tenvin',
    subtitle: 'İki üstün, iki esre, iki ötre: sona "n" sesi',
    emoji: 'بً',
    color: Color(0xFFDB2777),
    harakatLessonId: 'harakat_tenvin',
    quizKinds: [QuizKind.tenvin],
  ),
  AdultChapter(
    id: 'med',
    section: _sReading,
    title: 'Med (Uzatma)',
    subtitle: 'Elif, vav, ye ile sesi uzatmak',
    emoji: 'بَا',
    color: Color(0xFFCA8A04),
    harakatLessonId: 'harakat_9',
    quizKinds: [QuizKind.med],
  ),
  AdultChapter(
    id: 'kelimeler',
    section: _sQuran,
    title: 'Kur’an’dan Kelimeler',
    subtitle: 'Okunuş ve anlamlarıyla',
    emoji: 'اَللّٰهُ',
    color: Color(0xFF0D9488),
    quizKinds: [QuizKind.hearWord],
  ),
  AdultChapter(
    id: 'sinav',
    section: _sQuran,
    title: 'Genel Sınav',
    subtitle: 'Bütün konulardan 15 soru',
    emoji: '🎓',
    color: Color(0xFFB45309),
    quizCount: 15,
  ),
];

/// Hareke bölümlerinin yetişkinlere göre giriş metinleri.
const _adultIntros = <String, List<String>>{
  'cezm': [
    'Şimdiye kadar her harfin üstünde ya da altında bir hareke vardı. Bazen '
        'harfin üstünde küçük bir halka görürsünüz: buna cezm denir.',
    'Cezimli harf harekesiz, yani sessiz okunur ve kendinden önceki harfe '
        'bağlanır. Örneğin اَ (e) ile بْ (b) birleşir: اَبْ "eb" okunur.',
  ],
  'sedde': [
    'Harfin üstündeki küçük "w" şeklindeki işarete şedde denir. Şeddeli harf '
        'iki kez okunur: ilki sessiz (cezimli gibi), ikincisi harekesiyle.',
    'Örneğin رَبَّ kelimesindeki be şeddelidir: "rab-be" diye, be harfine '
        'bastırılarak okunur.',
  ],
  'tenvin': [
    'Tenvin, harekenin iki kez yazılmasıdır ve kelimenin sonunda okunan bir '
        '"n" sesi ekler.',
    'İki üstün "en" (بً ben), iki esre "in" (بٍ bin), iki ötre "un" '
        '(بٌ bun) okunur. İki üstünlü kelimelerin sonuna çoğunlukla bir '
        'elif eklenir; bu elif okunmaz.',
  ],
  'med': [
    'Med, uzatma demektir. Üç med harfi vardır: elif (ا), vav (و) ve ye (ي).',
    'Üstünlü harften sonra gelen elif sesi "â" diye uzatır (بَا bâ), '
        'ötreli harften sonra gelen vav "û" diye uzatır (بُو bû), esreli '
        'harften sonra gelen ye "î" diye uzatır (بِي bî). Uzatma yaklaşık '
        'iki hareke süresi kadardır.',
  ],
};

AdultChapter adultChapter(String id) =>
    adultChapters.firstWhere((c) => c.id == id);

/// Yetişkin ana sayfası: karşılama, kaldığınız yer ve bölümler.
class AdultHomeScreen extends ConsumerWidget {
  const AdultHomeScreen({super.key});

  void _open(BuildContext context, AdultChapter c) => context.push(
    c.id == 'sinav'
        ? AppRoutes.adultQuiz('sinav')
        : AppRoutes.adultChapter(c.id),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final done = adultChapters.where((c) => p.starsFor(c.unitId) > 0).length;
    final next = adultChapters
        .where((c) => p.starsFor(c.unitId) == 0)
        .firstOrNull;
    final sections = <String>{
      for (final c in adultChapters)
        if (c.section.isNotEmpty) c.section,
    }.toList();
    var number = 0;
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.hasName ? 'Merhaba ${p.callName}' : 'Merhaba',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: _ink,
                    ),
                  ),
                ),
                const SettingsButton(),
              ],
            ),
            const SizedBox(height: 12),
            _WelcomeCard(
              guide: p.guide,
              done: done,
              total: adultChapters.length,
              next: next,
              onContinue: next == null ? null : () => _open(context, next),
            ),
            for (final section in sections) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
                child: Text(
                  section.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 14,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w900,
                    color: _muted,
                  ),
                ),
              ),
              for (final c in adultChapters.where((c) => c.section == section))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ChapterTile(
                    index: ++number,
                    chapter: c,
                    stars: p.starsFor(c.unitId),
                    onTap: () => _open(context, c),
                  ),
                ),
              if (section == _sQuran)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ChapterTile(
                    index: null,
                    chapter: const AdultChapter(
                      id: 'sureler',
                      title: 'Kur’an-ı Kerim ve Dualar',
                      subtitle:
                          'Sübhaneke, namaz duaları, Fâtiha, kısa sureler ve '
                          'Âyetü’l-Kürsî: sade okuma sayfası',
                      emoji: '📖',
                      color: Color(0xFF15803D),
                    ),
                    stars: 0,
                    onTap: () => context.push(AppRoutes.adultQuran),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            TextButton.icon(
              key: const Key('to_child_mode'),
              onPressed: () =>
                  ref.read(progressProvider.notifier).setAdult(false),
              icon: const Icon(Icons.child_care_rounded),
              label: const Text(
                'Çocuk moduna geç (Elif-Ba Adası)',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rehber karakterle karşılama, ilerleme ve "kaldığınız yerden devam".
class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({
    required this.guide,
    required this.done,
    required this.total,
    required this.next,
    required this.onContinue,
  });

  final GuideCharacter guide;
  final int done;
  final int total;
  final AdultChapter? next;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF0EA5E9), Color(0xFF6366F1)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x336366F1),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: Color(0x33FFFFFF),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(4),
              child: GuidePortrait(guide: guide, size: 70),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                done == 0
                    ? 'Kur’an harflerini sıfırdan, acele etmeden öğreneceğiz. '
                          'Her gün 10–15 dakika yeterli.'
                    : done == total
                    ? 'Bütün bölümleri tamamladınız, maşallah! Sureler '
                          'bölümüyle okumaya devam edebilirsiniz.'
                    : 'Çok güzel ilerliyorsunuz. Kaldığınız yerden devam '
                          'edelim.',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: done / total,
            minHeight: 10,
            backgroundColor: const Color(0x33FFFFFF),
            color: const Color(0xFFFDE047),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$done / $total bölüm tamamlandı',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (next != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('adult_continue'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF4338CA),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: onContinue,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                done == 0
                    ? 'Başlayın: ${next!.title}'
                    : 'Devam: ${next!.title}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({
    required this.index,
    required this.chapter,
    required this.stars,
    required this.onTap,
  });

  final int? index;
  final AdultChapter chapter;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isEmoji = chapter.emoji.runes.first >= 0x1F000;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border(left: BorderSide(color: chapter.color, width: 6)),
          ),
          child: Row(
            children: [
              Container(
                width: 66,
                height: 66,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      chapter.color.withValues(alpha: 0.10),
                      chapter.color.withValues(alpha: 0.22),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: isEmoji
                    ? Text(chapter.emoji, style: const TextStyle(fontSize: 30))
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ArabicText(
                            chapter.emoji,
                            fontSize: 28,
                            height: 1.5,
                            color: chapter.color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      index == null
                          ? chapter.title
                          : '$index. ${chapter.title}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: _ink,
                      ),
                    ),
                    Text(
                      chapter.subtitle,
                      style: const TextStyle(fontSize: 13.5, color: _muted),
                    ),
                  ],
                ),
              ),
              if (stars > 0)
                const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF16A34A),
                  size: 30,
                )
              else
                Icon(Icons.chevron_right_rounded, color: chapter.color),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bölüm: sayfa sayfa anlatım; son sayfada sınav düğmesi.
class AdultChapterScreen extends ConsumerStatefulWidget {
  const AdultChapterScreen({super.key, required this.chapterId});
  final String chapterId;

  @override
  ConsumerState<AdultChapterScreen> createState() => _AdultChapterScreenState();
}

class _AdultChapterScreenState extends ConsumerState<AdultChapterScreen> {
  final _pages = PageController();
  int _page = 0;
  late final AdultChapter _chapter = adultChapter(widget.chapterId);
  late final List<Widget> _content = _buildPages();

  late final AudioService _audio;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
  }

  @override
  void dispose() {
    _pages.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  List<Widget> _buildPages() {
    final c = _chapter;
    final color = c.color;
    void syl(SyllableExample e) => _audio.playSyllable(e);
    switch (c.id) {
      case 'giris':
        return const [
          _TextPage(
            icon: Icons.menu_book_rounded,
            title: 'Kur’an alfabesi',
            paragraphs: [
              'Kur’an-ı Kerim Arap harfleriyle yazılır. Bu alfabede 28 harf '
                  'vardır; bunlara lamelif (لا) ve hemze (ء) de eklenerek '
                  'elifbada 30 işaret öğrenilir.',
              'Türkçede olduğu gibi her harfin bir adı ve bir sesi vardır. '
                  'Örneğin ب harfinin adı "Be", sesi "b"dir.',
            ],
            examples: ['ا', 'ب', 'ت', 'ث', 'ج'],
          ),
          _TextPage(
            icon: Icons.swap_horiz_rounded,
            title: 'Sağdan sola okunur',
            paragraphs: [
              'Arapça yazı sağdan sola yazılır ve okunur. Kur’an-ı Kerim’in '
                  'sayfaları da sağdan sola çevrilir.',
              'Bu uygulamada harf ve kelime listeleri de sağdan başlar. '
                  'Okurken gözünüzü sağdan sola gezdirmeye alışın.',
            ],
            tip:
                'İpucu: Parmağınızla satırın sağından başlayıp sola doğru '
                'takip etmek ilk günlerde çok işe yarar.',
          ),
          _TextPage(
            icon: Icons.music_note_rounded,
            title: 'Harfler harekeyle okunur',
            paragraphs: [
              'Kur’an harfleri tek başına ses vermez. Harfin üstüne veya altına '
                  'konan küçük işaretler (harekeler) harfi seslendirir.',
              'Önce harfleri tanıyacak, sonra üstün, esre ve ötre ile hece '
                  'okumayı, ardından cezm, şedde, tenvin ve uzatmayı '
                  'öğreneceksiniz. Her bölüm bir öncekinin üzerine kurulur.',
            ],
            examples: ['بَ', 'بِ', 'بُ'],
          ),
          _TextPage(
            icon: Icons.self_improvement_rounded,
            title: 'Nasıl çalışmalı?',
            paragraphs: [
              '1. Her sayfada harfe veya heceye dokunup dinleyin.',
              '2. Duyduğunuzu yüksek sesle, en az üç kez tekrar edin. Sesli '
                  'tekrar, öğrenmenin en önemli adımıdır.',
              '3. Alıştırma sayfalarında önce kendiniz okuyun, sonra dokunup '
                  'doğru okunuşla karşılaştırın.',
              '4. Bölüm sonundaki sınavı geçince bir sonraki bölüme geçin. '
                  'Zorlandığınız bölümü tekrar etmekten çekinmeyin.',
            ],
            tip:
                'Her gün 10–15 dakika, haftada bir uzun çalışmadan çok daha '
                'etkilidir. Mümkünse bir hocadan da dinleyerek ilerleyin.',
          ),
        ];
      case 'harfler1' || 'harfler2' || 'harfler3':
        final ids = c.letterIds!;
        final letters = ids.map(CurriculumRepository.letter).toList();
        return [
          _TextPage(
            icon: Icons.abc_rounded,
            title: c.title,
            paragraphs: [
              'Bu bölümde ${letters.length} harfi tek tek tanıyacaksınız. Her '
                  'sayfada harfin adı, sesi, nasıl söylendiği ve kelimenin '
                  'başında, ortasında, sonunda nasıl yazıldığı var.',
              'Harfe dokunun, adını dinleyin ve yüksek sesle tekrar edin. Beş '
                  'harfte bir kısa bir tekrar sayfası gelecek.',
            ],
            examples: [for (final l in letters) l.arabic],
          ),
          for (var i = 0; i < letters.length; i++) ...[
            _LetterPage(
              letter: letters[i],
              color: color,
              number: CurriculumRepository.letters.indexOf(letters[i]) + 1,
              onPlay: _audio.playLetter,
              onPlaySyllable: syl,
            ),
            if (i % 5 == 4)
              _ReviewPage(
                letters: letters.sublist(i - 4, i + 1),
                color: color,
                onPlay: _audio.playLetter,
              ),
          ],
        ];
      case 'yazilis':
        return [
          const _TextPage(
            icon: Icons.link_rounded,
            title: 'Harfler bitişik yazılır',
            paragraphs: [
              'Arapçada harflerin çoğu kendinden sonra gelen harfe bitişik '
                  'yazılır. Bu yüzden bir harf kelimenin başında, ortasında '
                  've sonunda biraz farklı görünür.',
              'Genelde harfin "gövdesi" aynı kalır, sadece kuyruğu kısalır ya '
                  'da uzar. Noktalar ise hiç değişmez; harfi tanımanın '
                  'anahtarı noktalardır.',
            ],
          ),
          _FormsPage(
            title: 'Aynı harf, dört yazılış',
            letters: [
              for (final id in ['be', 'cim', 'ayn', 'he', 'kef'])
                CurriculumRepository.letter(id),
            ],
            color: color,
            onPlay: _audio.playLetter,
          ),
          _NonJoiningPage(color: color, onPlay: _audio.playLetter),
          _JoinWordsPage(color: color, onPlay: syl),
        ];
      case 'ustun' || 'esre' || 'otre':
        final mark = c.id;
        final all = AdultCourse.syllables(mark);
        final concept = CurriculumRepository.harakatLessons
            .expand((l) => l.concepts)
            .firstWhere((k) => k.id == mark);
        return [
          _TextPage(
            icon: Icons.music_note_rounded,
            title: c.title,
            paragraphs: switch (mark) {
              'ustun' => const [
                'Üstün, harfin üstüne konan küçük eğik çizgidir (ـَ).',
                'Harfi "e" sesiyle okutur: بَ "be", تَ "te". Kalın harflerde '
                    've ra harfinde "a" sesi verir: صَ "sa", قَ "ka", رَ "ra".',
              ],
              'esre' => const [
                'Esre, harfin altına konan küçük eğik çizgidir (ـِ).',
                'Harfi "i" sesiyle okutur: بِ "bi", تِ "ti". Kalın harflerde '
                    '"ı" sesi verir: صِ "sı", قِ "kı".',
              ],
              _ => const [
                'Ötre, harfin üstüne konan küçük bir vav şeklidir (ـُ).',
                'Harfi "u" sesiyle okutur: بُ "bu", تُ "tu", قُ "ku".',
              ],
            },
            examples: [for (final e in concept.examples.take(3)) e.arabic],
            tip: mark == 'ustun'
                ? 'Kalın harfler: خ ص ض ط ظ غ ق. Bunları ağzınızı dolgun '
                      'açarak, kalın okuyun.'
                : null,
          ),
          if (mark == 'ustun') _ThickThinPage(color: color, onPlay: syl),
          for (var i = 0; i < all.length; i += 12)
            _SyllableTablePage(
              title: '${c.title} tablosu',
              items: all.skip(i).take(12).toList(),
              color: color,
              onPlay: syl,
            ),
          _PracticePage(
            title: 'Okuma alıştırması',
            items: (List.of(
              all,
            )..shuffle(math.Random(mark.hashCode))).take(8).toList(),
            color: color,
            onPlay: syl,
          ),
        ];
      case 'hece':
        final letters = [
          'be',
          'kef',
          'sad',
          'ra',
          'ayn',
          'nun',
        ].map(CurriculumRepository.letter).toList();
        return [
          const _TextPage(
            icon: Icons.record_voice_over_rounded,
            title: 'Üç hareke bir arada',
            paragraphs: [
              'Artık üstün, esre ve ötreyi biliyorsunuz. Aynı harfi üç '
                  'harekeyle sırayla okumak, okumayı hızlandırır: بَ بِ بُ '
                  '"be bi bu".',
              'Sonra heceleri yan yana getirip ilk kelimeleri okuyacağız. '
                  'Heceleri ayrı ayrı söyleyin, sonra birleştirin.',
            ],
          ),
          _SyllableTablePage(
            title: 'Be bi bu',
            items: [
              for (final l in letters)
                for (final m in ['ustun', 'esre', 'otre'])
                  AdultCourse.syllable(l, m),
            ],
            color: color,
            onPlay: syl,
            columns: 3,
          ),
          _PracticePage(
            title: 'İlk kelimeler',
            subtitle: 'Hece hece okuyun: ke-te-be. Sonra dokunup dinleyin.',
            items: AdultCourse.harakatWords.take(6).toList(),
            color: color,
            onPlay: syl,
          ),
          _PracticePage(
            title: 'Biraz daha',
            items: AdultCourse.harakatWords.skip(6).toList(),
            color: color,
            onPlay: syl,
          ),
        ];
      case 'kelimeler':
        const perPage = 4;
        final words = CurriculumRepository.words;
        return [
          const _TextPage(
            icon: Icons.translate_rounded,
            title: 'Kur’an’dan kelimeler',
            paragraphs: [
              'Öğrendiğiniz bütün işaretler bu kelimelerde bir arada. Kelimeye '
                  'dokunarak okunuşunu dinleyin, sonra kendiniz tekrar edin.',
              'Anlamlarını da öğrenmek, okurken Kur’an’la bağ kurmanıza yardım '
                  'eder.',
            ],
          ),
          for (var i = 0; i < words.length; i += perPage)
            _WordsPage(
              words: words.skip(i).take(perPage).toList(),
              onTap: (w) => _audio.playWord(w),
              color: color,
            ),
        ];
    }
    // Cezm, şedde, tenvin, med: hareke dersinin ilgili kavramları.
    final lesson = CurriculumRepository.harakatLessons.firstWhere(
      (l) => l.id == c.harakatLessonId,
    );
    final concepts = lesson.concepts.where(
      (k) => switch (c.id) {
        'cezm' => k.id == 'cezm',
        'sedde' => k.id == 'sedde',
        _ => true,
      },
    );
    final practice = switch (c.id) {
      'cezm' => AdultCourse.cezmWords,
      'sedde' => AdultCourse.seddeWords,
      'tenvin' => AdultCourse.tenvinWords,
      _ => AdultCourse.medWords,
    };
    return [
      _TextPage(
        icon: Icons.lightbulb_rounded,
        title: c.title,
        paragraphs: _adultIntros[c.id] ?? [lesson.intro],
      ),
      for (final concept in concepts)
        _ConceptPage(concept: concept, color: color, onTap: syl),
      _PracticePage(
        title: 'Okuma alıştırması',
        items: practice,
        color: color,
        onPlay: syl,
      ),
    ];
  }

  void _complete() {
    ref.read(progressProvider.notifier).recordUnit(_chapter.unitId, 3);
    _audio.playSfx(Sfx.star);
    context.pop();
  }

  void _go(int page) {
    _audio.stopVoice();
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _content.length - 1;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _chapter.color,
        foregroundColor: Colors.white,
        title: Text(
          _chapter.title,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '${_page + 1} / ${_content.length}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: (_page + 1) / _content.length,
            color: _chapter.color,
            backgroundColor: const Color(0xFFE2E8F0),
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (p) => setState(() => _page = p),
              children: _content,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  if (_page > 0)
                    OutlinedButton.icon(
                      onPressed: () => _go(_page - 1),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Geri'),
                    ),
                  const Spacer(),
                  FilledButton.icon(
                    key: const Key('adult_next'),
                    style: FilledButton.styleFrom(
                      backgroundColor: last
                          ? const Color(0xFF16A34A)
                          : _chapter.color,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 14,
                      ),
                    ),
                    onPressed: !last
                        ? () => _go(_page + 1)
                        : _chapter.hasQuiz
                        ? () => context.pushReplacement(
                            AppRoutes.adultQuiz(_chapter.id),
                          )
                        : _complete,
                    icon: Icon(
                      !last
                          ? Icons.arrow_forward_rounded
                          : _chapter.hasQuiz
                          ? Icons.quiz_rounded
                          : Icons.check_rounded,
                    ),
                    label: Text(
                      !last
                          ? 'İleri'
                          : _chapter.hasQuiz
                          ? 'Bölüm Sınavı'
                          : 'Bölümü Tamamla',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TextPage extends StatelessWidget {
  const _TextPage({
    required this.title,
    required this.paragraphs,
    this.icon = Icons.info_rounded,
    this.examples = const [],
    this.tip,
  });

  final String title;
  final List<String> paragraphs;
  final IconData icon;

  /// Büyük Arapça örnekler (sağdan sola).
  final List<String> examples;

  /// Mavi ipucu kutusu.
  final String? tip;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(22),
    children: [
      Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFFE0F2FE),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: const Color(0xFF0369A1)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w900,
                color: _ink,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      for (final p in paragraphs)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            p,
            style: const TextStyle(fontSize: 17.5, height: 1.55, color: _ink),
          ),
        ),
      if (examples.isNotEmpty)
        Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            textDirection: TextDirection.rtl,
            spacing: 16,
            children: [
              for (final e in examples)
                ArabicText(
                  e,
                  fontSize: 40,
                  height: 1.7,
                  color: const Color(0xFF1D4ED8),
                  fontWeight: FontWeight.w700,
                ),
            ],
          ),
        ),
      if (tip != null)
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF9C3),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFACC15), width: 2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.tips_and_updates_rounded,
                color: Color(0xFFCA8A04),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tip!,
                  style: const TextStyle(
                    fontSize: 15.5,
                    height: 1.45,
                    color: Color(0xFF713F12),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Tek harfin sayfası: büyük harf, adı, sesi, nasıl söylendiği,
/// dört yazılışı, üç harekeyle okunuşu ve benzer harfler.
class _LetterPage extends StatelessWidget {
  const _LetterPage({
    required this.letter,
    required this.color,
    required this.number,
    required this.onPlay,
    required this.onPlaySyllable,
  });

  final LetterModel letter;
  final Color color;
  final int number;
  final ValueChanged<LetterModel> onPlay;
  final ValueChanged<SyllableExample> onPlaySyllable;

  @override
  Widget build(BuildContext context) {
    final info = AdultCourse.info(letter.id);
    final twins = letter.twinIds.map(CurriculumRepository.letter).toList();
    final hasSyllables = letter.id != 'lamelif';
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      children: [
        GestureDetector(
          onTap: () => onPlay(letter),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color.lerp(color, Colors.white, 0.15)!, color],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$number. harf',
                        style: const TextStyle(
                          color: Color(0xCCFFFFFF),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        letter.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Sesi: ${info.say}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x33FFFFFF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.volume_up_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Dokun, dinle',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ArabicText(
                  letter.arabic,
                  fontSize: 110,
                  height: 1.5,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (info.thick)
          const _Badge(
            text: 'Kalın harf: ağzı dolgun açarak okunur',
            color: Color(0xFFB45309),
          ),
        _InfoBox(
          title: 'Nasıl söylenir?',
          text: info.how,
          icon: Icons.record_voice_over_rounded,
          color: color,
        ),
        if (hasSyllables) ...[
          const SizedBox(height: 10),
          _InfoBox(
            title: 'Harekeyle okunuşu',
            icon: Icons.music_note_rounded,
            color: color,
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Row(
                children: [
                  for (final m in ['ustun', 'esre', 'otre'])
                    Expanded(
                      child: _SyllableChip(
                        item: AdultCourse.syllable(letter, m),
                        color: color,
                        onTap: onPlaySyllable,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        _InfoBox(
          title: 'Yazılışı',
          icon: Icons.edit_rounded,
          color: color,
          text: letter.joinsNext
              ? 'Kendinden sonraki harfe bitişir.'
              : 'Kendinden sonraki harfe bitişmez; ondan sonra gelen harf '
                    'ayrı başlar.',
          child: _FormsStrip(letter: letter, color: color),
        ),
        if (twins.isNotEmpty) ...[
          const SizedBox(height: 10),
          _InfoBox(
            title: 'Karıştırmayın',
            icon: Icons.compare_arrows_rounded,
            color: color,
            text: 'Bu harflerin gövdesi aynı; fark noktalarda.',
            child: Wrap(
              spacing: 10,
              textDirection: TextDirection.rtl,
              children: [
                for (final t in [letter, ...twins])
                  ActionChip(
                    onPressed: () => onPlay(t),
                    backgroundColor: t == letter
                        ? color.withValues(alpha: 0.15)
                        : Colors.white,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ArabicText(
                          t.arabic,
                          fontSize: 30,
                          height: 1.5,
                          color: _ink,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          t.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(Icons.campaign_rounded, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({
    required this.title,
    required this.icon,
    required this.color,
    this.text,
    this.child,
  });

  final String title;
  final IconData icon;
  final Color color;
  final String? text;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ],
        ),
        if (text != null) ...[
          const SizedBox(height: 6),
          Text(
            text!,
            style: const TextStyle(fontSize: 16, height: 1.45, color: _ink),
          ),
        ],
        if (child != null) ...[const SizedBox(height: 8), child!],
      ],
    ),
  );
}

class _FormsStrip extends StatelessWidget {
  const _FormsStrip({required this.letter, required this.color});
  final LetterModel letter;
  final Color color;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Row(
      children: [
        for (final (label, form) in [
          ('Yalın', letter.isolatedForm),
          ('Başta', letter.initialForm),
          ('Ortada', letter.medialForm),
          ('Sonda', letter.finalForm),
        ])
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  ArabicText(form, fontSize: 32, height: 1.6, color: _ink),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class _SyllableChip extends StatelessWidget {
  const _SyllableChip({
    required this.item,
    required this.color,
    required this.onTap,
  });

  final SyllableExample item;
  final Color color;
  final ValueChanged<SyllableExample> onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(3),
    child: _Card(
      onTap: () => onTap(item),
      child: Column(
        children: [
          ArabicText(
            item.arabic,
            fontSize: 34,
            height: 1.6,
            color: color,
            fontWeight: FontWeight.w700,
          ),
          Text(
            item.reading,
            style: const TextStyle(fontWeight: FontWeight.w900, color: _ink),
          ),
        ],
      ),
    ),
  );
}

/// Son beş harfin tekrarı: adlar gizli, dokununca görünür ve okunur.
class _ReviewPage extends StatefulWidget {
  const _ReviewPage({
    required this.letters,
    required this.color,
    required this.onPlay,
  });

  final List<LetterModel> letters;
  final Color color;
  final ValueChanged<LetterModel> onPlay;

  @override
  State<_ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<_ReviewPage> {
  final _shown = <String>{};

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      const Text(
        'Kısa tekrar',
        style: TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w900,
          color: _ink,
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Her harfin adını önce kendiniz söyleyin, sonra dokunup kontrol edin.',
        style: TextStyle(fontSize: 16, color: _muted, height: 1.4),
      ),
      const SizedBox(height: 14),
      Directionality(
        textDirection: TextDirection.rtl,
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final l in widget.letters)
              SizedBox(
                width: 104,
                child: _Card(
                  onTap: () {
                    setState(() => _shown.add(l.id));
                    widget.onPlay(l);
                  },
                  child: Column(
                    children: [
                      ArabicText(
                        l.arabic,
                        fontSize: 52,
                        height: 1.6,
                        color: widget.color,
                        fontWeight: FontWeight.w700,
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Text(
                          _shown.contains(l.id) ? l.name : 'Adı?',
                          key: ValueKey(_shown.contains(l.id)),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: _shown.contains(l.id) ? _ink : _muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

/// Bir hece tablosu: dokun, dinle, tekrar et.
class _SyllableTablePage extends StatelessWidget {
  const _SyllableTablePage({
    required this.title,
    required this.items,
    required this.color,
    required this.onPlay,
    this.columns = 4,
  });

  final String title;
  final List<SyllableExample> items;
  final Color color;
  final ValueChanged<SyllableExample> onPlay;
  final int columns;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w900,
          color: _ink,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Sağdan sola, sırayla okuyun. Emin olmadığınız heceye dokunup dinleyin.',
        style: TextStyle(fontSize: 15, color: _muted, height: 1.4),
      ),
      const SizedBox(height: 12),
      Directionality(
        textDirection: TextDirection.rtl,
        child: GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: columns,
          childAspectRatio: columns == 3 ? 1.15 : 0.95,
          children: [
            for (final e in items)
              _SyllableChip(item: e, color: color, onTap: onPlay),
          ],
        ),
      ),
    ],
  );
}

/// Okuma alıştırması: okunuş gizli; önce kendiniz okuyun, sonra dokunun.
class _PracticePage extends StatefulWidget {
  const _PracticePage({
    required this.title,
    required this.items,
    required this.color,
    required this.onPlay,
    this.subtitle =
        'Önce kendiniz sesli okuyun. Sonra dokunup doğru okunuşla '
        'karşılaştırın.',
  });

  final String title;
  final String subtitle;
  final List<SyllableExample> items;
  final Color color;
  final ValueChanged<SyllableExample> onPlay;

  @override
  State<_PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<_PracticePage> {
  final _shown = <String>{};

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Row(
        children: [
          const Icon(Icons.mic_rounded, color: Color(0xFFDC2626)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              widget.title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: _ink,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        widget.subtitle,
        style: const TextStyle(fontSize: 15, color: _muted, height: 1.4),
      ),
      const SizedBox(height: 12),
      for (final e in widget.items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _Card(
            onTap: () {
              setState(() => _shown.add(e.id));
              widget.onPlay(e);
            },
            child: Row(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: _shown.contains(e.id)
                        ? Text(
                            e.reading,
                            key: const ValueKey(true),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: _ink,
                            ),
                          )
                        : const Text(
                            'Okuyun, sonra dokunun',
                            key: ValueKey(false),
                            style: TextStyle(fontSize: 15, color: _muted),
                          ),
                  ),
                ),
                ArabicText(
                  e.arabic,
                  fontSize: 42,
                  height: 1.7,
                  color: widget.color,
                  fontWeight: FontWeight.w700,
                ),
                const SizedBox(width: 6),
                Icon(
                  _shown.contains(e.id)
                      ? Icons.check_circle_rounded
                      : Icons.touch_app_rounded,
                  color: _shown.contains(e.id)
                      ? const Color(0xFF16A34A)
                      : widget.color,
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Aynı harfin dört yazılışı, birkaç harf için.
class _FormsPage extends StatelessWidget {
  const _FormsPage({
    required this.title,
    required this.letters,
    required this.color,
    required this.onPlay,
  });

  final String title;
  final List<LetterModel> letters;
  final Color color;
  final ValueChanged<LetterModel> onPlay;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w900,
          color: _ink,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Sağdan sola: yalın, başta, ortada, sonda. Gövdeyi ve noktaları takip '
        'edin.',
        style: TextStyle(fontSize: 15, color: _muted, height: 1.4),
      ),
      const SizedBox(height: 12),
      for (final l in letters)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _Card(
            onTap: () => onPlay(l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.name,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
                _FormsStrip(letter: l, color: color),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Kendinden sonraki harfe bitişmeyen altı harf.
class _NonJoiningPage extends StatelessWidget {
  const _NonJoiningPage({required this.color, required this.onPlay});
  final Color color;
  final ValueChanged<LetterModel> onPlay;

  @override
  Widget build(BuildContext context) {
    final letters = AdultCourse.nonJoining
        .map(CurriculumRepository.letter)
        .toList();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Bitişmeyen 6 harf',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: _ink,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Bu harfler kendinden önceki harfe bitişir ama kendinden sonrakine '
          'bitişmez. Onlardan sonra gelen harf, sanki kelimenin başındaymış '
          'gibi yazılır. Kelimenin ortasında bir boşluk görürseniz çoğu zaman '
          'sebebi bu harflerdir.',
          style: TextStyle(fontSize: 16.5, color: _ink, height: 1.5),
        ),
        const SizedBox(height: 14),
        Directionality(
          textDirection: TextDirection.rtl,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final l in letters)
                SizedBox(
                  width: 100,
                  child: _Card(
                    onTap: () => onPlay(l),
                    child: Column(
                      children: [
                        ArabicText(
                          l.arabic,
                          fontSize: 50,
                          height: 1.6,
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                        Text(
                          l.name,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Kelimeleri harflerine ayırma: كَتَبَ = كـ + ـتـ + ـبَ
class _JoinWordsPage extends StatelessWidget {
  const _JoinWordsPage({required this.color, required this.onPlay});
  final Color color;
  final ValueChanged<SyllableExample> onPlay;

  static const _words = [
    ('كَتَبَ', 'Ke-te-be', ['kef', 'te', 'be']),
    ('خَلَقَ', 'Ha-la-ka', ['hi', 'lam', 'kaf']),
    ('ذَهَبَ', 'Ze-he-be', ['zel', 'he', 'be']),
    ('وَجَدَ', 'Ve-ce-de', ['vav', 'cim', 'dal']),
    ('نَصَرَ', 'Ne-sa-ra', ['nun', 'sad', 'ra']),
  ];

  /// Harfin kelimedeki yerine göre yazılışı.
  static String _part(List<LetterModel> ls, int i) {
    final l = ls[i];
    final prev = i > 0 && ls[i - 1].joinsNext;
    final next = i < ls.length - 1 && l.joinsNext;
    return '${prev ? LetterModel.tatweel : ''}${l.arabic}'
        '${next ? LetterModel.tatweel : ''}';
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'Kelimeyi harflerine ayıralım',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w900,
          color: _ink,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Solda kelime, sağda harfleri. Zel (ذ), vav (و) gibi bitişmeyen '
        'harflerden sonra kelimenin nasıl bölündüğüne dikkat edin.',
        style: TextStyle(fontSize: 15, color: _muted, height: 1.4),
      ),
      const SizedBox(height: 12),
      for (final (arabic, reading, ids) in _words)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _Card(
            onTap: () => onPlay(
              SyllableExample(
                id: 'j_$reading',
                arabic: arabic,
                reading: reading,
              ),
            ),
            child: Row(
              children: [
                Column(
                  children: [
                    ArabicText(
                      arabic,
                      fontSize: 40,
                      height: 1.7,
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                    Text(
                      reading,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const Spacer(),
                const Text('=', style: TextStyle(fontSize: 26, color: _muted)),
                const Spacer(),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Row(
                    children: [
                      for (var i = 0; i < ids.length; i++) ...[
                        if (i > 0)
                          const Text(
                            ' + ',
                            style: TextStyle(fontSize: 20, color: _muted),
                          ),
                        ArabicText(
                          _part(
                            ids.map(CurriculumRepository.letter).toList(),
                            i,
                          ),
                          fontSize: 32,
                          height: 1.7,
                          color: _ink,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Kalın ve ince harflerin üstünle okunuşu yan yana.
class _ThickThinPage extends StatelessWidget {
  const _ThickThinPage({required this.color, required this.onPlay});
  final Color color;
  final ValueChanged<SyllableExample> onPlay;

  static const _pairs = [
    ('sin', 'sad'),
    ('te', 'ti'),
    ('kef', 'kaf'),
    ('dal', 'dad'),
    ('zel', 'zi'),
  ];

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'İnce harf, kalın harf',
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w900,
          color: _ink,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Bazı harflerin bir ince, bir kalın "kardeşi" vardır. Üstün ince '
        'harfte "e", kalın harfte "a" okunur. Çiftleri dinleyip farkı '
        'kulağınıza yerleştirin.',
        style: TextStyle(fontSize: 15.5, color: _ink, height: 1.45),
      ),
      const SizedBox(height: 12),
      for (final (thin, thick) in _pairs)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              children: [
                for (final id in [thin, thick])
                  Expanded(
                    child: _SyllableChip(
                      item: AdultCourse.syllable(
                        CurriculumRepository.letter(id),
                        'ustun',
                      ),
                      color: id == thick ? const Color(0xFFB45309) : color,
                      onTap: onPlay,
                    ),
                  ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    elevation: 1,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(10), child: child),
    ),
  );
}

class _WordsPage extends StatelessWidget {
  const _WordsPage({
    required this.words,
    required this.onTap,
    required this.color,
  });

  final List<WordModel> words;
  final ValueChanged<WordModel> onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      for (final w in words)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _Card(
            onTap: () => onTap(w),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.reading,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: _ink,
                        ),
                      ),
                      Text(
                        w.meaning,
                        style: const TextStyle(fontSize: 15, color: _muted),
                      ),
                      if (w.source != null)
                        Text(
                          w.source!,
                          style: TextStyle(fontSize: 13, color: color),
                        ),
                    ],
                  ),
                ),
                ArabicText(
                  w.arabic,
                  fontSize: 44,
                  height: 1.6,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
                const SizedBox(width: 6),
                Icon(Icons.volume_up_rounded, color: color),
              ],
            ),
          ),
        ),
    ],
  );
}

class _ConceptPage extends StatelessWidget {
  const _ConceptPage({
    required this.concept,
    required this.color,
    required this.onTap,
  });

  final HarakatConcept concept;
  final Color color;
  final ValueChanged<SyllableExample> onTap;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      Row(
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: ArabicText(
              concept.symbol,
              fontSize: 44,
              height: 1.6,
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              concept.name,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: _ink,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Text(
        concept.description,
        style: const TextStyle(fontSize: 17, height: 1.5, color: _ink),
      ),
      const SizedBox(height: 14),
      const Text(
        'Dokunup dinleyin:',
        style: TextStyle(fontWeight: FontWeight.w800, color: _muted),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        textDirection: TextDirection.rtl,
        children: [
          for (final e in concept.examples)
            SizedBox(
              width: 96,
              child: _Card(
                onTap: () => onTap(e),
                child: Column(
                  children: [
                    ArabicText(
                      e.arabic,
                      fontSize: 38,
                      height: 1.6,
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                    Text(
                      e.reading,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      for (final pair in concept.comparePairs) ...[
        const SizedBox(height: 14),
        _Card(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final e in [pair.first, pair.second])
                    InkWell(
                      onTap: () => onTap(e),
                      child: Column(
                        children: [
                          ArabicText(
                            e.arabic,
                            fontSize: 38,
                            height: 1.6,
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                          Text(
                            e.reading,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              if (pair.note != null)
                Text(
                  pair.note!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _muted),
                ),
            ],
          ),
        ),
      ],
    ],
  );
}

/// Bölüm sınavı: hangisi bu ses / bu harf / bu kelime?
class AdultQuizScreen extends ConsumerStatefulWidget {
  const AdultQuizScreen({super.key, required this.chapterId});
  final String chapterId;

  @override
  ConsumerState<AdultQuizScreen> createState() => _AdultQuizScreenState();
}

class _AdultQuizScreenState extends ConsumerState<AdultQuizScreen> {
  late final AdultChapter _chapter = adultChapter(widget.chapterId);
  late final List<QuizQuestion> _qs = buildQuiz(
    math.Random(),
    count: _chapter.quizCount,
    optionCount: 4,
    hard: true,
    only: _chapter.quizKinds.isEmpty ? null : _chapter.quizKinds,
    letterPool: _chapter.letterPool,
    syllablePool: _chapter.syllablePool,
  );
  int _i = 0;
  int? _chosen;
  int _correct = 0;
  bool _done = false;

  late final AudioService _audio;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioServiceProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  @override
  void dispose() {
    _audio.stopVoice();
    super.dispose();
  }

  QuizQuestion get _q => _qs[_i];

  Future<void> _ask() async {
    if (!mounted || _done) return;
    final q = _q;
    if (q.sound != null) {
      await q.sound!.play(_audio);
    } else {
      await _audio.speakGuide(q.prompt.text, key: q.prompt.key);
    }
  }

  Future<void> _answer(int i) async {
    if (_chosen != null) return;
    final ok = i == _q.correct;
    ref
        .read(progressProvider.notifier)
        .recordAnswer(correct: ok, unitId: ok ? null : _q.answer.id);
    _audio.playSfx(ok ? Sfx.correct : Sfx.wrong);
    setState(() {
      _chosen = i;
      if (ok) _correct++;
    });
    if (!ok) _q.answer.play(_audio);
    await Future<void>.delayed(Duration(milliseconds: ok ? 900 : 1800));
    if (!mounted) return;
    if (_i + 1 >= _qs.length) {
      final ratio = _correct / _qs.length;
      final stars = ratio >= 0.9
          ? 3
          : ratio >= 0.7
          ? 2
          : 1;
      if (ratio >= 0.6) {
        ref.read(progressProvider.notifier).recordUnit(_chapter.unitId, stars);
      }
      _audio.playSfx(Sfx.star);
      setState(() => _done = true);
      return;
    }
    setState(() {
      _i++;
      _chosen = null;
    });
    _ask();
  }

  Color _tileColor(int i) {
    if (_chosen == null) return Colors.white;
    if (i == _q.correct) return const Color(0xFFDCFCE7);
    if (i == _chosen) return const Color(0xFFFEE2E2);
    return Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _chapter.color,
        foregroundColor: Colors.white,
        title: Text(
          '${_chapter.title} · Sınav',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: _done ? _result() : _question(),
    );
  }

  Widget _result() {
    final passed = _correct / _qs.length >= 0.6;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(passed ? '🎉' : '📘', style: const TextStyle(fontSize: 72)),
            const SizedBox(height: 10),
            Text(
              '$_correct / ${_qs.length} doğru',
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: _ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              passed
                  ? 'Tebrikler, bu bölümü tamamladınız!'
                  : 'Biraz daha tekrar edelim. Anlatımı yeniden gözden '
                        'geçirip sınavı tekrar deneyebilirsiniz.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, color: _muted, height: 1.4),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _chapter.color),
              onPressed: () =>
                  context.pushReplacement(AppRoutes.adultQuiz(_chapter.id)),
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Sınavı Tekrarla'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Bölümlere dön'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _question() {
    final q = _q;
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Soru ${_i + 1} / ${_qs.length}',
                style: const TextStyle(
                  color: _muted,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                '✓ $_correct',
                style: const TextStyle(
                  color: Color(0xFF16A34A),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (_i + 1) / _qs.length,
            color: _chapter.color,
            backgroundColor: const Color(0xFFE2E8F0),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  q.prompt.text,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
              ),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: _chapter.color),
                onPressed: _ask,
                icon: const Icon(Icons.volume_up_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.3,
                children: [
                  for (var i = 0; i < q.options.length; i++)
                    Material(
                      key: ValueKey('a${_i}_$i'),
                      color: _tileColor(i),
                      borderRadius: BorderRadius.circular(16),
                      elevation: 1,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _chosen == null ? () => _answer(i) : null,
                        child: Center(
                          child: ArabicText(
                            q.options[i].arabic,
                            fontSize: 48,
                            height: 1.6,
                            color: _ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
