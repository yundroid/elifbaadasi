import 'dart:math' as math;

/// Bir kelimenin okunuş sonucu.
enum WordResult { correct, wrong, missing }

/// Çocuğun okuduğu (konuşma tanımanın duyduğu) metni ayetin kelimeleriyle
/// karşılaştırır.
///
/// Telefonların konuşma tanıma servisleri Arapçayı harekesiz yazar. Bu
/// yüzden karşılaştırma harfler üzerinden yapılır: atlanan, yanlış ya da
/// bambaşka okunan kelimeler yakalanır; yalnızca harekesi yanlış okunan
/// kelimeler (ör. "ehad" yerine "ehid") her zaman yakalanamaz.
abstract final class RecitationChecker {
  /// Harekeleri, Kur'an işaretlerini ve yazım farklarını temizler.
  static String normalize(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      // Harekeler, tenvin, şedde, cezm, üstün elif ve Kur'an durak işaretleri
      if ((r >= 0x064B && r <= 0x065F) ||
          r == 0x0670 ||
          (r >= 0x06D6 && r <= 0x06ED) ||
          r == 0x0640) {
        continue;
      }
      final c = switch (r) {
        0x0623 || 0x0625 || 0x0622 || 0x0671 => 0x0627, // أ إ آ ٱ → ا
        0x0649 => 0x064A, // ى → ي
        0x0629 => 0x0647, // ة → ه
        0x0624 => 0x0648, // ؤ → و
        0x0626 => 0x064A, // ئ → ي
        0x0621 => -1, // ء
        _ => r,
      };
      if (c < 0) continue;
      // Yalnızca Arap harfleri ve boşluk kalsın.
      if ((c >= 0x0621 && c <= 0x064A) || c == 0x20) {
        b.writeCharCode(c);
      } else if (c == 0x0A || c == 0x09) {
        b.write(' ');
      }
    }
    return b.toString().replaceAll(RegExp(' +'), ' ').trim();
  }

  static List<String> words(String s) =>
      normalize(s).split(' ').where((w) => w.isNotEmpty).toList();

  /// 0..1 arası benzerlik (1 = aynı).
  static double similarity(String a, String b) {
    if (a == b) return 1;
    if (a.isEmpty || b.isEmpty) return 0;
    // Uzatma elifleri ve "ال" takısı gibi küçük farklar için elifsiz de dene.
    final a2 = a.replaceAll('ا', '');
    final b2 = b.replaceAll('ا', '');
    if (a2.isNotEmpty && a2 == b2) return 0.95;
    final d = _levenshtein(a, b);
    return 1 - d / math.max(a.length, b.length);
  }

  /// Bir kelimenin doğru sayılması için gereken benzerlik.
  static const threshold = 0.67;

  /// Beklenen her kelime için sonuç. Kelimeler sırayla hizalanır; araya
  /// giren fazladan kelimeler yok sayılır.
  static List<WordResult> check(List<String> expected, String heard) {
    final exp = [for (final w in expected) normalize(w)];
    final got = words(heard);
    final n = exp.length;
    final m = got.length;
    // Hizalama: kelime eşleştirme maliyeti (1 - benzerlik), atlama 1.
    final cost = List.generate(n + 1, (_) => List<double>.filled(m + 1, 0));
    for (var i = 1; i <= n; i++) {
      cost[i][0] = i.toDouble();
    }
    for (var j = 1; j <= m; j++) {
      cost[0][j] = j * 0.6; // fazladan kelime daha ucuz
    }
    for (var i = 1; i <= n; i++) {
      for (var j = 1; j <= m; j++) {
        final sim = similarity(exp[i - 1], got[j - 1]);
        cost[i][j] = [
          cost[i - 1][j - 1] + (1 - sim),
          cost[i - 1][j] + 1,
          cost[i][j - 1] + 0.6,
        ].reduce(math.min);
      }
    }
    // Geri izleme
    final result = List<WordResult>.filled(n, WordResult.missing);
    var i = n;
    var j = m;
    while (i > 0 && j > 0) {
      final sim = similarity(exp[i - 1], got[j - 1]);
      if ((cost[i][j] - (cost[i - 1][j - 1] + (1 - sim))).abs() < 1e-9) {
        result[i - 1] = sim >= threshold
            ? WordResult.correct
            : WordResult.wrong;
        i--;
        j--;
      } else if ((cost[i][j] - (cost[i - 1][j] + 1)).abs() < 1e-9) {
        result[i - 1] = WordResult.missing;
        i--;
      } else {
        j--;
      }
    }
    return result;
  }

  static int _levenshtein(String a, String b) {
    final s = a.runes.toList();
    final t = b.runes.toList();
    var prev = List<int>.generate(t.length + 1, (j) => j);
    for (var i = 1; i <= s.length; i++) {
      final cur = List<int>.filled(t.length + 1, 0)..[0] = i;
      for (var j = 1; j <= t.length; j++) {
        cur[j] = [
          prev[j] + 1,
          cur[j - 1] + 1,
          prev[j - 1] + (s[i - 1] == t[j - 1] ? 0 : 1),
        ].reduce(math.min);
      }
      prev = cur;
    }
    return prev[t.length];
  }
}
