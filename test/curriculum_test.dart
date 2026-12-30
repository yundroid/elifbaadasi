import 'package:elif_ba_adasi/data/curriculum_data.dart';
import 'package:elif_ba_adasi/features/harakat_words/word_builder_screen.dart';
import 'package:elif_ba_adasi/models/island_model.dart';
import 'package:elif_ba_adasi/models/lesson_unit_model.dart';
import 'package:elif_ba_adasi/data/letter_stories.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Müfredat', () {
    test('6 harf adası × 5 harf = 30 benzersiz harf', () {
      final letterIslands = CurriculumRepository.islands
          .where((i) => i.section == IslandSection.letters)
          .toList();
      expect(letterIslands, hasLength(6));
      for (final island in letterIslands) {
        expect(island.unitIds, hasLength(5), reason: island.title);
      }
      final ids = letterIslands.expand((i) => i.unitIds).toSet();
      expect(ids, hasLength(30));
      expect(CurriculumRepository.letters, hasLength(30));
      for (final id in ids) {
        expect(CurriculumRepository.tryLetter(id), isNotNull, reason: id);
      }
    });

    test('adalar sıralı ve bölümler tam', () {
      final islands = CurriculumRepository.islands;
      for (var i = 0; i < islands.length; i++) {
        expect(islands[i].index, i);
      }
      expect(
        islands.where((i) => i.section == IslandSection.harakat),
        hasLength(4),
      );
      expect(
        islands.where((i) => i.section == IslandSection.words),
        hasLength(1),
      );
      expect(
        islands.where((i) => i.section == IslandSection.surahs),
        hasLength(1),
      );
    });

    test('her harfin çizim yolu 0..1 kutusunda ve noktaları tutarlı', () {
      for (final l in CurriculumRepository.letters) {
        expect(l.strokes, isNotEmpty, reason: l.id);
        for (final s in l.strokes) {
          expect(s.length, greaterThanOrEqualTo(2), reason: l.id);
          for (final p in [...s, ...l.dots]) {
            expect(p.dx, inInclusiveRange(0, 1), reason: l.id);
            expect(p.dy, inInclusiveRange(0, 1), reason: l.id);
          }
        }
        expect(l.hasDots, l.dotZone != DotZone.none, reason: l.id);
        for (final t in l.twinIds) {
          expect(
            CurriculumRepository.tryLetter(t),
            isNotNull,
            reason: '${l.id}→$t',
          );
        }
      }
    });

    test('nokta sayıları doğru', () {
      int dots(String id) => CurriculumRepository.letter(id).dotCount;
      expect(dots('elif'), 0);
      expect(dots('be'), 1);
      expect(dots('te'), 2);
      expect(dots('se'), 3);
      expect(dots('sin2'), 3);
      expect(dots('kaf'), 2);
      expect(dots('ye'), 2);
      expect(CurriculumRepository.letter('be').dotZone, DotZone.below);
      expect(CurriculumRepository.letter('cim').dotZone, DotZone.inside);
    });

    test('Nokta Avı havuzu her harf adasında dolu', () {
      for (final island in CurriculumRepository.islands.where(
        (i) => i.section == IslandSection.letters,
      )) {
        final pool = CurriculumRepository.dotHunterPool(island);
        expect(pool.where((l) => l.hasDots), isNotEmpty, reason: island.title);
      }
    });

    test('hareke dersleri: cevap her zaman seçenekler arasında', () {
      expect(CurriculumRepository.harakatLessons, hasLength(4));
      for (final h in CurriculumRepository.harakatLessons) {
        for (final q in h.quiz) {
          expect(
            q.options,
            contains(q.answer.arabic),
            reason: '${h.id} ${q.answer.id}',
          );
        }
      }
    });

    test('kelimeler: parçalar birleşince tam kelimeyi verir', () {
      final lengths = <int>{};
      for (final w in CurriculumRepository.words) {
        expect(w.pieces.join(), w.arabic, reason: w.id);
        lengths.add(w.letterCount);
      }
      expect(lengths, containsAll([2, 3, 4]));
    });

    test('sureler ve namaz duaları, ayetlerde kelime var', () {
      expect(CurriculumRepository.surahs, hasLength(20));
      // Adadaki sıra ile listedeki sure kimlikleri aynı.
      expect(
        CurriculumRepository.island('island_11').unitIds.toSet(),
        CurriculumRepository.surahs.map((s) => s.id).toSet(),
      );
      expect(CurriculumRepository.surah('ettehiyyatu').ayahs, hasLength(4));
      expect(CurriculumRepository.surah('kunut1').ayahs, hasLength(4));
      expect(CurriculumRepository.surah('kunut2').ayahs, hasLength(3));
      for (final s in CurriculumRepository.surahs) {
        expect(s.ayahs, isNotEmpty);
        for (final a in s.ayahs) {
          expect(a.words, isNotEmpty);
          expect(a.transliteration, isNotEmpty);
        }
      }
      expect(CurriculumRepository.surah('fatiha').ayahs, hasLength(7));
      expect(CurriculumRepository.surah('ihlas').ayahs, hasLength(4));
      expect(CurriculumRepository.surah('kevser').ayahs, hasLength(3));
      expect(CurriculumRepository.surah('fil').ayahs, hasLength(5));
      expect(CurriculumRepository.surah('kureys').ayahs, hasLength(4));
      expect(CurriculumRepository.surah('maun').ayahs, hasLength(7));
      expect(CurriculumRepository.surah('kafirun').ayahs, hasLength(6));
      expect(CurriculumRepository.surah('nasr').ayahs, hasLength(3));
      expect(CurriculumRepository.surah('tebbet').ayahs, hasLength(5));
      expect(CurriculumRepository.surah('felak').ayahs, hasLength(5));
      expect(CurriculumRepository.surah('nas').ayahs, hasLength(6));
    });
  });

  group('Harf formları', () {
    test('bağlanan ve bağlanmayan harfler', () {
      final be = CurriculumRepository.letter('be');
      expect(be.initialForm, 'بـ');
      expect(be.medialForm, 'ـبـ');
      expect(be.finalForm, 'ـب');
      final dal = CurriculumRepository.letter('dal');
      expect(dal.initialForm, 'د');
      expect(dal.medialForm, 'ـد');
      final hemze = CurriculumRepository.letter('hemze');
      expect(hemze.finalForm, 'ء');
    });

    test('kelime yapbozu parça biçimleri', () {
      const pieces = ['كَ', 'تَ', 'بَ'];
      expect(contextualPiece(pieces, 0), 'كَـ');
      expect(contextualPiece(pieces, 1), 'ـتَـ');
      expect(contextualPiece(pieces, 2), 'ـبَ');

      // Vav sonrakine bağlanmaz: وَ + سْ → سْ baş formunda.
      const v = ['وَ', 'سْ', 'وَ', 'سَ'];
      expect(contextualPiece(v, 0), 'وَ');
      expect(contextualPiece(v, 1), 'سْـ');
      expect(contextualPiece(v, 2), 'ـوَ');
      expect(contextualPiece(v, 3), 'سَ');
    });
  });

  test('harf çizgi filmi: her harfin cümlesi var, nokta bilgisi doğru', () {
    const counts = ['bir nokta', 'iki nokta', 'üç nokta'];
    for (final l in CurriculumRepository.letters) {
      expect(LetterStories.has(l.id), isTrue, reason: l.id);
      final line = LetterStories.of(l);
      expect(line, contains(l.name), reason: l.id);
      if (l.dotCount == 0) {
        expect(line, isNot(contains(' nokta var')), reason: l.id);
        expect(line, isNot(contains('noktayı')), reason: l.id);
      } else {
        expect(
          line,
          anyOf(contains(counts[l.dotCount - 1]), contains('noktayı')),
          reason: l.id,
        );
        if (l.dotZone.name == 'below') {
          expect(line, contains('Altımda'), reason: l.id);
        }
      }
    }
  });
}
