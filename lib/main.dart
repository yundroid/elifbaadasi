import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/services/asset_registry.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fontlar assets/google_fonts içinde gömülü: uygulama tamamen çevrimdışı çalışır.
  GoogleFonts.config.allowRuntimeFetching = false;

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  final storage = await StorageService.create();
  await AssetRegistry.load();

  runApp(
    ProviderScope(
      overrides: [storageServiceProvider.overrideWithValue(storage)],
      child: const ElifBaApp(),
    ),
  );
}

class ElifBaApp extends ConsumerStatefulWidget {
  const ElifBaApp({super.key});

  @override
  ConsumerState<ElifBaApp> createState() => _ElifBaAppState();
}

class _ElifBaAppState extends ConsumerState<ElifBaApp>
    with WidgetsBindingObserver {
  DateTime _sessionStart = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Ses servisini erkenden başlat (efektleri önden yükler).
    ref.read(audioServiceProvider);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Ebeveyn raporu için oyun süresini dakika olarak biriktir.
    if (state == AppLifecycleState.paused) {
      final minutes = DateTime.now().difference(_sessionStart).inMinutes;
      if (minutes > 0) ref.read(progressProvider.notifier).addMinutes(minutes);
      ref.read(audioServiceProvider).stopVoice();
    } else if (state == AppLifecycleState.resumed) {
      _sessionStart = DateTime.now();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Elif-Ba Adası',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    );
  }
}
