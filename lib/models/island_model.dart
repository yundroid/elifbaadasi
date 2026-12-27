import 'dart:ui' show Color;

/// Haritadaki takımada bölümleri.
enum IslandSection { letters, harakat, words, surahs, funfair }

extension IslandSectionLabel on IslandSection {
  String get label => switch (this) {
    IslandSection.letters => 'Harfler Takımadası',
    IslandSection.harakat => 'Harekeler Takımadası',
    IslandSection.words => 'Kelimeler Adası',
    IslandSection.surahs => 'Sureler ve Dualar Zirvesi',
    IslandSection.funfair => 'Eğlence Adası',
  };
}

/// Haritadaki tek bir ada.
class IslandModel {
  const IslandModel({
    required this.id,
    required this.index,
    required this.title,
    required this.emoji,
    required this.section,
    required this.color,
    this.unitIds = const [],
  });

  final String id;

  /// Haritadaki sırası (0 en alttaki ilk ada).
  final int index;
  final String title;

  /// Ada üzerinde gösterilen simge.
  final String emoji;
  final IslandSection section;

  /// Adanın çimen/tepe rengi.
  final Color color;

  /// Ada içindeki öğrenme birimleri (harf, kelime, sure kimlikleri).
  final List<String> unitIds;

  int get number => index + 1;
}

/// Haritanın en üstünde, henüz yapılmamış "yakında" adaları. İçerikleri
/// belli olunca gerçek adaya dönüşecekler.
class ComingSoonIsland {
  const ComingSoonIsland({required this.id, required this.color});

  final String id;
  final Color color;
}
