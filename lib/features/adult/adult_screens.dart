import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/services/audio_service.dart';
import '../../data/curriculum_data.dart';
import '../../models/lesson_unit_model.dart';
import '../../shared/widgets/arabic_text.dart';
import '../../shared/widgets/parental_gate.dart';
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
    this.quizKinds = const [],
    this.harakatLessonId,
    this.quizCount = 8,
  });

  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  final Color color;
  final List<QuizKind> quizKinds;
  final String? harakatLessonId;
  final int quizCount;

  String get unitId => 'adult_$id';
}

const adultChapters = [
  AdultChapter(
    id: 'harfler',
    title: 'Harfler',
    subtitle: '30 harf: yazılışı, adı ve sesi',
    emoji: 'ا',
    color: Color(0xFF2563EB),
    quizKinds: [QuizKind.hearLetter, QuizKind.nameLetter],
  ),
  AdultChapter(
    id: 'hareke',
    title: 'Üstün, Esre, Ötre',
    subtitle: 'Harfe ses veren işaretler',
    emoji: 'بَ',
    color: Color(0xFF16A34A),
    harakatLessonId: 'harakat_7',
    quizKinds: [QuizKind.hearSyllable],
  ),
  AdultChapter(
    id: 'tenvin',
    title: 'Tenvin',
    subtitle: 'İki üstün, iki esre, iki ötre',
    emoji: 'بً',
    color: Color(0xFFDB2777),
    harakatLessonId: 'harakat_tenvin',
    quizKinds: [QuizKind.tenvin],
  ),
  AdultChapter(
    id: 'cezm',
    title: 'Cezm ve Şedde',
    subtitle: 'Sessiz harf ve çift okunuş',
    emoji: 'بّ',
    color: Color(0xFF9333EA),
    harakatLessonId: 'harakat_8',
    quizKinds: [QuizKind.cezm, QuizKind.sedde],
  ),
  AdultChapter(
    id: 'med',
    title: 'Med Harfleri',
    subtitle: 'Uzatma: elif, vav, ye',
    emoji: 'بَا',
    color: Color(0xFFEA580C),
    harakatLessonId: 'harakat_9',
    quizKinds: [QuizKind.med],
  ),
  AdultChapter(
    id: 'kelimeler',
    title: 'Kelimeler',
    subtitle: 'Kur’an’dan kelimeler: okunuş ve anlam',
    emoji: 'قُلْ',
    color: Color(0xFF0D9488),
    quizKinds: [QuizKind.hearWord],
  ),
  AdultChapter(
    id: 'sinav',
    title: 'Genel Sınav',
    subtitle: 'Bütün konulardan 15 soru',
    emoji: '🎓',
    color: Color(0xFFCA8A04),
    quizCount: 15,
  ),
];

/// Hareke bölümlerinin yetişkinlere göre giriş metinleri.
const _adultIntros = <String, List<String>>{
  'hareke': [
    'Arap yazısında harfler tek başına okunmaz; harfin üstüne veya altına '
        'konan küçük işaretler (harekeler) harfe ses verir.',
    'Üstün harfin üstüne konan eğik çizgidir ve "e" ya da kalın harflerde '
        '"a" sesi verir: بَ (be). Esre harfin altına konur ve "i" sesi '
        'verir: بِ (bi). Ötre harfin üstüne konan küçük vav şeklidir ve "u" '
        'sesi verir: بُ (bu).',
    'Sonraki sayfalarda her harekeyi örnekleriyle göreceksiniz. Örneklere '
        'dokunup dinleyin ve sesli tekrar edin.',
  ],
  'tenvin': [
    'Tenvin, harekenin iki kez yazılmasıdır ve kelimenin sonunda okunan bir '
        '"n" sesi ekler.',
    'İki üstün "en" (بً ben), iki esre "in" (بٍ bin), iki ötre "un" '
        '(بٌ bun) okunur. İki üstünlü kelimelerin sonuna çoğunlukla bir '
        'elif eklenir; bu elif okunmaz.',
  ],
  'cezm': [
    'Cezm, harfin üstüne konan küçük bir halkadır ve o harfin harekesiz, '
        'sessiz okunacağını gösterir. Cezimli harf kendinden önceki harfe '
        'bağlanarak okunur: اَبْ (eb).',
    'Şedde, harfin üstüne konan küçük bir "w" şeklidir ve harfin iki kez '
        'okunacağını gösterir: ilki cezimli, ikincisi harekeli okunur. '
        'Örneğin رَبَّ "rab-be" okunur.',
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

/// Yetişkin ana sayfası.
class AdultHomeScreen extends ConsumerWidget {
  const AdultHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final done = adultChapters.where((c) => p.starsFor(c.unitId) > 0).length;
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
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
                IconButton(
                  tooltip: 'Ayarlar',
                  icon: const Icon(Icons.settings_rounded, color: _muted),
                  onPressed: () async {
                    if (await showParentalGate(context) && context.mounted) {
                      context.push(AppRoutes.parent);
                    }
                  },
                ),
              ],
            ),
            const Text(
              'Kur’an harflerini adım adım, kendi hızınızda öğrenin. '
              'Her bölümde kısa bir anlatım ve sonunda bir sınav var.',
              style: TextStyle(fontSize: 15, color: _muted, height: 1.4),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: done / adultChapters.length,
                minHeight: 10,
                backgroundColor: const Color(0xFFE2E8F0),
                color: const Color(0xFF16A34A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$done / ${adultChapters.length} bölüm tamamlandı',
              style: const TextStyle(
                color: _muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < adultChapters.length; i++) ...[
              _ChapterTile(
                index: i + 1,
                chapter: adultChapters[i],
                stars: p.starsFor(adultChapters[i].unitId),
                onTap: () => context.push(
                  adultChapters[i].id == 'sinav'
                      ? AppRoutes.adultQuiz('sinav')
                      : AppRoutes.adultChapter(adultChapters[i].id),
                ),
              ),
              if (i == adultChapters.length - 2) ...[
                const SizedBox(height: 10),
                _ChapterTile(
                  index: null,
                  chapter: const AdultChapter(
                    id: 'sureler',
                    title: 'Sureler ve Dualar',
                    subtitle: 'Sübhaneke, Fâtiha, Fil’den Nâs’a kısa sureler',
                    emoji: '📖',
                    color: Color(0xFFB45309),
                  ),
                  stars: 0,
                  onTap: () => context.push(AppRoutes.surahs),
                ),
              ],
              const SizedBox(height: 10),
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
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: chapter.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: isEmoji
                    ? Text(chapter.emoji, style: const TextStyle(fontSize: 30))
                    : ArabicText(
                        chapter.emoji,
                        fontSize: 30,
                        height: 1.5,
                        color: chapter.color,
                        fontWeight: FontWeight.w700,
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
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: _ink,
                      ),
                    ),
                    Text(
                      chapter.subtitle,
                      style: const TextStyle(fontSize: 14, color: _muted),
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
    if (c.id == 'harfler') {
      const perPage = 6;
      final letters = CurriculumRepository.letters;
      return [
        const _TextPage(
          title: 'Arap harfleri',
          paragraphs: [
            'Kur’an-ı Kerim Arap harfleriyle yazılır ve sağdan sola okunur.',
            'Bu bölümde harfleri tek tek göreceksiniz. Harfe dokunduğunuzda '
                'adını duyarsınız. Altındaki not, harfin çıkardığı sesi ve '
                'yazılışını hatırlamanıza yardım eder.',
            'Bazı harfler birbirine çok benzer; aralarındaki fark yalnızca '
                'noktalardır (ب ت ث gibi). Noktaların yerine ve sayısına '
                'dikkat edin.',
          ],
        ),
        for (var i = 0; i < letters.length; i += perPage)
          _LetterGridPage(
            letters: letters.skip(i).take(perPage).toList(),
            onTap: (l) => _audio.playLetter(l),
            color: c.color,
          ),
      ];
    }
    if (c.id == 'kelimeler') {
      const perPage = 4;
      final words = CurriculumRepository.words;
      return [
        const _TextPage(
          title: 'Harfleri birleştirmek',
          paragraphs: [
            'Arapçada harflerin çoğu kendinden sonraki harfe bitişik yazılır; '
                'bu yüzden bir harfin kelimenin başında, ortasında ve sonunda '
                'yazılışı biraz değişir.',
            'Bu bölümde Kur’an’da geçen kısa kelimeleri harekeleriyle '
                'okuyacaksınız. Kelimeye dokunarak okunuşunu dinleyin, sonra '
                'kendiniz tekrar edin.',
          ],
        ),
        for (var i = 0; i < words.length; i += perPage)
          _WordsPage(
            words: words.skip(i).take(perPage).toList(),
            onTap: (w) => _audio.playWord(w),
            color: c.color,
          ),
      ];
    }
    final lesson = CurriculumRepository.harakatLessons.firstWhere(
      (l) => l.id == c.harakatLessonId,
    );
    return [
      _TextPage(
        title: lesson.title,
        paragraphs: _adultIntros[c.id] ?? [lesson.intro],
      ),
      for (final concept in lesson.concepts)
        _ConceptPage(
          concept: concept,
          color: c.color,
          onTap: (e) => _audio.playSyllable(e),
        ),
    ];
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
                    onPressed: last
                        ? () => context.pushReplacement(
                            AppRoutes.adultQuiz(_chapter.id),
                          )
                        : () => _go(_page + 1),
                    icon: Icon(
                      last ? Icons.quiz_rounded : Icons.arrow_forward_rounded,
                    ),
                    label: Text(
                      last ? 'Bölüm Sınavı' : 'İleri',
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
  const _TextPage({required this.title, required this.paragraphs});
  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(22),
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w900,
          color: _ink,
        ),
      ),
      const SizedBox(height: 14),
      for (final p in paragraphs)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            p,
            style: const TextStyle(fontSize: 17, height: 1.5, color: _ink),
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

class _LetterGridPage extends StatelessWidget {
  const _LetterGridPage({
    required this.letters,
    required this.onTap,
    required this.color,
  });

  final List<LetterModel> letters;
  final ValueChanged<LetterModel> onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => GridView.count(
    padding: const EdgeInsets.all(16),
    crossAxisCount: 2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: 0.92,
    children: [
      for (final l in letters)
        _Card(
          onTap: () => onTap(l),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ArabicText(
                    l.arabic,
                    fontSize: 62,
                    height: 1.5,
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    l.name,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.volume_up_rounded, size: 20, color: color),
                ],
              ),
              Text(
                l.sound,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(fontSize: 13, color: _muted),
              ),
            ],
          ),
        ),
    ],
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
