/// Derleme zamanı uygulama ayarları.
abstract final class AppConfig {
  /// Deneme sürümü: açıkken her açılışta tüm adalar, harfler ve oyunlar
  /// kilitsiz başlar (ebeveyn panelindeki "Tüm adaları aç" ayarı açılır).
  /// Yayın öncesi `false` yapın.
  static bool unlockAllForTesting = true;
}
