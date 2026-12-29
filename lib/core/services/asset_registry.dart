import 'package:flutter/services.dart';

/// Pakette gerçekten bulunan asset'lerin listesi.
///
/// Ses ve animasyon dosyaları henüz eklenmemiş olabilir; uygulama bu sınıfa
/// sorarak dosya yoksa TTS veya CustomPainter yedeklerine geçer ve asla
/// "asset bulunamadı" hatasıyla kırılmaz.
class AssetRegistry {
  AssetRegistry._();

  static Set<String> _assets = const {};
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _assets = manifest.listAssets().toSet();
    } catch (_) {
      _assets = const {};
    }
    _loaded = true;
  }

  static bool has(String path) => _assets.contains(path);

  static Iterable<String> get all => _assets;

  /// Testler için.
  static void debugSetAssets(Set<String> assets) {
    _assets = assets;
    _loaded = true;
  }
}
