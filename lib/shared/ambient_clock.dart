import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Süs animasyonları (dalgalar, balıklar, palmiyeler...) için ortak saat.
///
/// Her widget kendi 60 fps'lik AnimationController'ını çalıştırmak yerine bu
/// saati dinler; saat saniyede 30 kez ilerler ve dinleyen kalmayınca durur.
/// Böylece harita ve oyunlar eski telefonlarda da akıcı kalır.
class AmbientClock extends ChangeNotifier {
  AmbientClock._();
  static final AmbientClock instance = AmbientClock._();

  static const _frame = Duration(milliseconds: 33);

  Timer? _timer;
  final Stopwatch _watch = Stopwatch();
  int _listeners = 0;

  /// Saniye cinsinden geçen süre.
  double get seconds => _watch.elapsedMicroseconds / 1e6;

  /// Testlerde süs animasyonlarını durdurmak için.
  static bool enabled = true;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _listeners++;
    if (enabled && _timer == null) {
      _watch.start();
      _timer = Timer.periodic(_frame, (_) => notifyListeners());
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    _listeners--;
    if (_listeners <= 0) {
      _listeners = 0;
      _timer?.cancel();
      _timer = null;
      _watch.stop();
    }
  }

  @override
  // ignore: must_call_super
  void dispose() {
    // Tekil nesne: hiç atılmaz.
  }
}

/// [AmbientClock] her ilerlediğinde yeniden çizilen basit sarmalayıcı.
class AmbientBuilder extends StatelessWidget {
  const AmbientBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, double seconds) builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AmbientClock.instance,
    builder: (context, _) => builder(context, AmbientClock.instance.seconds),
  );
}
