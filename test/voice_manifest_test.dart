import 'dart:convert';
import 'dart:io';

import 'package:elif_ba_adasi/data/curriculum_data.dart';
import 'package:elif_ba_adasi/data/voice_lines.dart';
import 'package:elif_ba_adasi/models/lesson_unit_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Seslendirme manifesti: `tool/voice/generate_voice.py` bu listeyi okuyup
/// her satır için bir ses dosyası üretir.
///
/// Müfredat ya da baykuş cümleleri değişince manifesti yenileyin:
///   UPDATE_VOICE_MANIFEST=1 flutter test test/voice_manifest_test.dart
const manifestPath = 'tool/voice/voice_manifest.json';

class VoiceItem {
  VoiceItem(this.category, this.path, this.lang, this.text);
  final String category;
  final String path;
  final String lang;
  final String text;

  Map<String, String> toJson() => {
    'category': category,
    'path': path,
    'lang': lang,
    'text': text,
  };
}

List<VoiceItem> buildManifest() {
  final items = <VoiceItem>[];

  for (final line in VoiceLines.all()) {
    items.add(
      VoiceItem('guide', 'assets/audio/guide/${line.key}.mp3', 'tr', line.text),
    );
  }

  for (final l in CurriculumRepository.letters) {
    items.add(
      VoiceItem(
        'letters',
        'assets/audio/letters/${l.id}.mp3',
        'ar',
        l.arabicName,
      ),
    );
  }

  final syllables = <String, SyllableExample>{};
  void addSyllable(SyllableExample e) {
    final existing = syllables[e.id];
    if (existing != null && existing.arabic != e.arabic) {
      throw StateError('Aynı hece kimliği farklı metinle: ${e.id}');
    }
    syllables[e.id] = e;
  }

  for (final h in CurriculumRepository.harakatLessons) {
    for (final c in h.concepts) {
      c.examples.forEach(addSyllable);
      for (final p in c.comparePairs) {
        addSyllable(p.first);
        addSyllable(p.second);
      }
    }
    for (final q in h.quiz) {
      addSyllable(q.answer);
    }
  }
  // Kelime yapbozunda parçaya dokununca çalan sesler (word_builder_screen).
  for (final w in CurriculumRepository.words) {
    for (var i = 0; i < w.pieces.length; i++) {
      addSyllable(
        SyllableExample(id: '${w.id}_$i', arabic: w.pieces[i], reading: ''),
      );
    }
  }
  for (final e in syllables.values) {
    items.add(
      VoiceItem('harakat', 'assets/audio/harakat/${e.id}.mp3', 'ar', e.arabic),
    );
  }

  for (final w in CurriculumRepository.words) {
    items.add(
      VoiceItem('words', 'assets/audio/words/${w.id}.mp3', 'ar', w.arabic),
    );
  }

  // Sureler bilerek yok: tilavet bir hafızın gerçek kaydı olmalıdır.
  items.sort((a, b) => a.path.compareTo(b.path));
  return items;
}

String encodeManifest(List<VoiceItem> items) =>
    '${const JsonEncoder.withIndent('  ').convert([for (final i in items) i.toJson()])}\n';

void main() {
  test('ses dosyası yolları benzersiz', () {
    final items = buildManifest();
    final paths = items.map((i) => i.path).toSet();
    expect(paths.length, items.length);
    expect(items.where((i) => i.path.contains('/surahs/')), isEmpty);
  });

  test('baykuş cümlesi anahtarları benzersiz', () {
    final keys = VoiceLines.all().map((l) => l.key).toList();
    expect(keys.toSet().length, keys.length);
  });

  test('manifest güncel', () {
    final expected = encodeManifest(buildManifest());
    final file = File(manifestPath);
    if (Platform.environment['UPDATE_VOICE_MANIFEST'] == '1') {
      file.createSync(recursive: true);
      file.writeAsStringSync(expected);
    }
    expect(
      file.existsSync() ? file.readAsStringSync() : '',
      expected,
      reason: 'Manifest eski. Yenilemek için: UPDATE_VOICE_MANIFEST=1 flutter test test/voice_manifest_test.dart',
    );
  });
}
