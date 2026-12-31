/// Kaşif çocuk avatarı.
enum ExplorerAvatar { elif, kerem }

extension ExplorerAvatarInfo on ExplorerAvatar {
  String get displayName => switch (this) {
    ExplorerAvatar.elif => 'Elif',
    ExplorerAvatar.kerem => 'Kerem',
  };
}

/// Ekranda eşlik eden rehber karakter.
enum GuideCharacter { owl, teacherF, teacherM, cat, book, rose }

extension GuideCharacterInfo on GuideCharacter {
  String get displayName => switch (this) {
    GuideCharacter.owl => 'Bilge Baykuş',
    GuideCharacter.teacherF => 'Meryem Öğretmen',
    GuideCharacter.teacherM => 'Yusuf Hoca',
    GuideCharacter.cat => 'Pamuk Kedi',
    GuideCharacter.book => 'Kitap Dostu',
    GuideCharacter.rose => 'Gül Kız',
  };
}

/// Yaş modu.
enum AgeMode {
  /// 4–6 yaş: sesli yönlendirme, geniş çizim toleransı, 6 kartlı hafıza oyunu.
  little,

  /// 7–10 yaş: hızlı geçiş, hassas çizim, 8 kartlı hafıza oyunu, bulmacalar.
  big,
}

extension AgeModeRules on AgeMode {
  String get label => switch (this) {
    AgeMode.little => '4–6 Yaş · Minik Kaşif',
    AgeMode.big => '7–10 Yaş · Usta Kaşif',
  };

  /// Harf çiziminde tamamlanma için gereken kontrol noktası oranı.
  double get tracingThreshold => this == AgeMode.little ? 0.80 : 0.90;

  /// Parmağın kontrol noktasına "değmiş" sayılacağı yarıçap (tuval boyutuna oran).
  double get tracingTolerance => this == AgeMode.little ? 0.085 : 0.06;

  int get memoryCardCount => this == AgeMode.little ? 6 : 12;

  /// Metinleri gizle, sesli yönlendirmeye güven.
  bool get minimalText => this == AgeMode.little;

  /// Balonların süzülme hızı (ekran yüksekliği / saniye).
  double get balloonSpeed => this == AgeMode.little ? 0.09 : 0.15;
}

/// Cihazda kalıcı tutulan tüm çocuk ilerlemesi ve ayarlar.
class UserProgress {
  const UserProgress({
    this.avatar,
    this.childName = '',
    this.adult = false,
    this.ageMode = AgeMode.little,
    this.unitStars = const {},
    this.gameStars = const {},
    this.gameLevels = const {},
    this.levelStars = const {},
    this.completedIslands = const {},
    this.correctAnswers = 0,
    this.wrongAnswers = 0,
    this.mistakesByUnit = const {},
    this.minutesPlayed = 0,
    this.lastPlayedAt,
    this.showTransliteration = true,
    this.soundEffects = true,
    this.voiceGuidance = true,
    this.unlockAll = false,
    this.guide = GuideCharacter.owl,
    this.guideNames = const {},
  });

  /// Rehber karakter (ayarlardan değiştirilebilir).
  final GuideCharacter guide;

  /// Kullanıcının rehberlere verdiği adlar (rehber anahtarı → ad).
  final Map<String, String> guideNames;

  /// Rehberin görünen adı: kullanıcı ad verdiyse o, yoksa varsayılan ad.
  String guideName([GuideCharacter? g]) {
    final c = g ?? guide;
    final custom = guideNames[c.name]?.trim() ?? '';
    return custom.isEmpty ? c.displayName : custom;
  }

  final ExplorerAvatar? avatar;

  /// Çocuğun kendi adı (boşsa kaşifin adı kullanılır).
  final String childName;

  /// Yetişkin modu: oyunsuz, sayfa sayfa hızlı öğrenme ve sınav.
  final bool adult;
  final AgeMode ageMode;

  /// Birim kimliği -> 0..3 yıldız (harf, hareke dersi, kelime, sure).
  final Map<String, int> unitStars;

  /// "`adaId:oyunId`" -> 0..3 yıldız.
  final Map<String, int> gameStars;

  /// "`adaId:oyunId`" -> geçilen en yüksek seviye.
  final Map<String, int> gameLevels;

  /// "`adaId:oyunId:seviye`" -> 1..3 yıldız.
  final Map<String, int> levelStars;
  final Set<String> completedIslands;

  final int correctAnswers;
  final int wrongAnswers;

  /// Ebeveyn raporu için: hangi birimde kaç hata yapıldı.
  final Map<String, int> mistakesByUnit;
  final int minutesPlayed;
  final DateTime? lastPlayedAt;

  final bool showTransliteration;
  final bool soundEffects;
  final bool voiceGuidance;

  /// Ebeveyn ayarı: tüm adaları kilitsiz aç.
  final bool unlockAll;

  bool get hasProfile => avatar != null || adult;

  bool get hasName => childName.trim().isNotEmpty;

  /// Baykuşun çocuğa seslendiği ad.
  String get callName =>
      hasName ? childName.trim() : (avatar?.displayName ?? 'Kaşif');

  int get totalStars =>
      unitStars.values.fold(0, (a, b) => a + b) +
      gameStars.values.fold(0, (a, b) => a + b);

  double get accuracy {
    final total = correctAnswers + wrongAnswers;
    return total == 0 ? 0 : correctAnswers / total;
  }

  int starsFor(String unitId) => unitStars[unitId] ?? 0;
  int gameStarsFor(String islandId, String gameId) =>
      gameStars['$islandId:$gameId'] ?? 0;

  int levelReached(String islandId, String gameId) =>
      gameLevels['$islandId:$gameId'] ?? 0;

  int levelStarsFor(String islandId, String gameId, int level) =>
      levelStars['$islandId:$gameId:$level'] ?? 0;

  UserProgress copyWith({
    ExplorerAvatar? avatar,
    String? childName,
    bool? adult,
    AgeMode? ageMode,
    Map<String, int>? unitStars,
    Map<String, int>? gameStars,
    Map<String, int>? gameLevels,
    Map<String, int>? levelStars,
    Set<String>? completedIslands,
    int? correctAnswers,
    int? wrongAnswers,
    Map<String, int>? mistakesByUnit,
    int? minutesPlayed,
    DateTime? lastPlayedAt,
    bool? showTransliteration,
    bool? soundEffects,
    bool? voiceGuidance,
    bool? unlockAll,
    GuideCharacter? guide,
    Map<String, String>? guideNames,
  }) {
    return UserProgress(
      avatar: avatar ?? this.avatar,
      childName: childName ?? this.childName,
      adult: adult ?? this.adult,
      ageMode: ageMode ?? this.ageMode,
      unitStars: unitStars ?? this.unitStars,
      gameStars: gameStars ?? this.gameStars,
      gameLevels: gameLevels ?? this.gameLevels,
      levelStars: levelStars ?? this.levelStars,
      completedIslands: completedIslands ?? this.completedIslands,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      wrongAnswers: wrongAnswers ?? this.wrongAnswers,
      mistakesByUnit: mistakesByUnit ?? this.mistakesByUnit,
      minutesPlayed: minutesPlayed ?? this.minutesPlayed,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      showTransliteration: showTransliteration ?? this.showTransliteration,
      soundEffects: soundEffects ?? this.soundEffects,
      voiceGuidance: voiceGuidance ?? this.voiceGuidance,
      unlockAll: unlockAll ?? this.unlockAll,
      guide: guide ?? this.guide,
      guideNames: guideNames ?? this.guideNames,
    );
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'avatar': avatar?.name,
    'childName': childName,
    'adult': adult,
    'ageMode': ageMode.name,
    'unitStars': unitStars,
    'gameStars': gameStars,
    'gameLevels': gameLevels,
    'levelStars': levelStars,
    'completedIslands': completedIslands.toList(),
    'correctAnswers': correctAnswers,
    'wrongAnswers': wrongAnswers,
    'mistakesByUnit': mistakesByUnit,
    'minutesPlayed': minutesPlayed,
    'lastPlayedAt': lastPlayedAt?.toIso8601String(),
    'showTransliteration': showTransliteration,
    'soundEffects': soundEffects,
    'voiceGuidance': voiceGuidance,
    'unlockAll': unlockAll,
    'guide': guide.name,
    'guideNames': guideNames,
  };

  factory UserProgress.fromJson(Map<String, dynamic> json) {
    Map<String, int> intMap(Object? raw) => raw is Map
        ? raw.map((k, v) => MapEntry(k.toString(), (v as num).toInt()))
        : const {};

    T? byName<T extends Enum>(List<T> values, Object? name) {
      for (final v in values) {
        if (v.name == name) return v;
      }
      return null;
    }

    return UserProgress(
      avatar: byName(ExplorerAvatar.values, json['avatar']),
      childName: json['childName'] as String? ?? '',
      adult: json['adult'] as bool? ?? false,
      ageMode: byName(AgeMode.values, json['ageMode']) ?? AgeMode.little,
      unitStars: intMap(json['unitStars']),
      gameStars: intMap(json['gameStars']),
      gameLevels: intMap(json['gameLevels']),
      levelStars: intMap(json['levelStars']),
      completedIslands: {
        for (final e in (json['completedIslands'] as List? ?? const []))
          e.toString(),
      },
      correctAnswers: (json['correctAnswers'] as num?)?.toInt() ?? 0,
      wrongAnswers: (json['wrongAnswers'] as num?)?.toInt() ?? 0,
      mistakesByUnit: intMap(json['mistakesByUnit']),
      minutesPlayed: (json['minutesPlayed'] as num?)?.toInt() ?? 0,
      lastPlayedAt: DateTime.tryParse(json['lastPlayedAt'] as String? ?? ''),
      showTransliteration: json['showTransliteration'] as bool? ?? true,
      soundEffects: json['soundEffects'] as bool? ?? true,
      voiceGuidance: json['voiceGuidance'] as bool? ?? true,
      unlockAll: json['unlockAll'] as bool? ?? false,
      guide: byName(GuideCharacter.values, json['guide']) ?? GuideCharacter.owl,
      guideNames: {
        for (final e in (json['guideNames'] as Map? ?? const {}).entries)
          if (e.value is String) e.key.toString(): e.value as String,
      },
    );
  }
}
