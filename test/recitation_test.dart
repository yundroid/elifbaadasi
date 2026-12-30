import 'package:elif_ba_adasi/core/services/recitation_checker.dart';
import 'package:elif_ba_adasi/data/curriculum_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ihlas1 = CurriculumRepository.surah('ihlas').ayahs.first.words;
  final fatiha1 = CurriculumRepository.surah('fatiha').ayahs.first.words;

  test('harekeler ve yazım farkları temizlenir', () {
    expect(
      RecitationChecker.normalize('قُلْ هُوَ اللّٰهُ اَحَدٌ'),
      'قل هو الله احد',
    );
    expect(RecitationChecker.normalize('أَحَدٌ'), 'احد');
  });

  test('doğru okuma: bütün kelimeler doğru', () {
    // Konuşma tanıma harekesiz yazar.
    final r = RecitationChecker.check(ihlas1, 'قل هو الله أحد');
    expect(r, everyElement(WordResult.correct));
    final f = RecitationChecker.check(fatiha1, 'بسم الله الرحمن الرحيم');
    expect(f, everyElement(WordResult.correct));
  });

  test('eksik ve yanlış kelime bulunur', () {
    final missing = RecitationChecker.check(ihlas1, 'قل هو الله');
    expect(missing.last, WordResult.missing);
    expect(missing.take(3), everyElement(WordResult.correct));

    final wrong = RecitationChecker.check(ihlas1, 'قل هو الرحمن أحد');
    expect(wrong[2], WordResult.wrong);
    expect(wrong[0], WordResult.correct);
    expect(wrong[3], WordResult.correct);
  });

  test('hiç ses yoksa hepsi eksik', () {
    expect(
      RecitationChecker.check(ihlas1, ''),
      everyElement(WordResult.missing),
    );
  });
}
