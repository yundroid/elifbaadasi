import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Süs animasyonları (dalgalar, balıklar, palmiyeler...) için ortak saat.
///
/// Her widget kendi AnimationController'ını çalıştırmak yerine bu saati
/// dinler. Saat ekranın yenilenmesiyle (vsync) eş zamanlı ilerler ama en
/// fazla saniyede ~30 kez haber verir; dinleyen kalmayınca durur. Böylece
/// kareler düzenli gelir ve eski telefonlar yorulmaz.
class AmbientClock extends ChangeNotifier {
  AmbientClock._();
  static final AmbientClock instance = AmbientClock._();

  /// İki haber arasındaki en kısa süre (60 Hz'de her iki karede bir).
  static const _minStep = Duration(milliseconds: 30);

  Ticker? _ticker;
  Duration _lastNotify = Duration.zero;
  Duration _base = Duration.zero;
  Duration _elapsed = Duration.zero;
  int _listeners = 0;

  /// Saniye cinsinden geçen süre.
  double get seconds => (_base + _elapsed).inMicroseconds / 1e6;

  /// Testlerde süs animasyonlarını durdurmak için.
  static bool enabled = true;

  void _tick(Duration elapsed) {
    _elapsed = elapsed;
    if (elapsed - _lastNotify < _minStep) return;
    _lastNotify = elapsed;
    notifyListeners();
  }

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _listeners++;
    if (enabled && _ticker == null) {
      _lastNotify = Duration.zero;
      _ticker = Ticker(_tick, debugLabel: 'AmbientClock')..start();
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    _listeners--;
    if (_listeners <= 0) {
      _listeners = 0;
      _base += _elapsed;
      _elapsed = Duration.zero;
      _ticker?.dispose();
      _ticker = null;
    }
  }

  @override
  // ignore: must_call_super
  void dispose() {
    // Tekil nesne: hiç atılmaz.
  }
}

/// [AmbientClock] her ilerlediğinde yeniden çizilen sarmalayıcı.
///
/// Ekranın dışındaysa (ör. haritanın kaydırılmış kısmı) ya da üstünde başka
/// bir sayfa açıksa (oyun açıkken arkada kalan harita) yeniden kurulmaz;
/// böylece görünmeyen süsler işlemciyi meşgul etmez.
class AmbientBuilder extends StatefulWidget {
  const AmbientBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, double seconds) builder;

  @override
  State<AmbientBuilder> createState() => _AmbientBuilderState();
}

class _AmbientBuilderState extends State<AmbientBuilder> {
  ValueListenable<TickerModeData>? _tickerMode;

  @override
  void initState() {
    super.initState();
    AmbientClock.instance.addListener(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mode = TickerMode.getValuesNotifier(context);
    if (!identical(mode, _tickerMode)) {
      _tickerMode?.removeListener(_onModeChanged);
      _tickerMode = mode..addListener(_onModeChanged);
    }
  }

  @override
  void dispose() {
    _tickerMode?.removeListener(_onModeChanged);
    AmbientClock.instance.removeListener(_onTick);
    super.dispose();
  }

  void _onModeChanged() {
    if (_tickerMode?.value.enabled ?? true) _onTick();
  }

  bool get _visible {
    if (!(_tickerMode?.value.enabled ?? true)) return false;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return true;
    final view = View.maybeOf(context);
    if (view == null) return true;
    final screen = Offset.zero & (view.physicalSize / view.devicePixelRatio);
    final origin = box.localToGlobal(Offset.zero);
    // Biraz pay bırak: kenara yakın süsler zıplarken kesilmesin.
    return screen.inflate(60).overlaps(origin & box.size);
  }

  void _onTick() {
    if (mounted && _visible) setState(() {});
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, AmbientClock.instance.seconds);
}
