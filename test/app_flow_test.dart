import 'package:elif_ba_adasi/core/providers/app_providers.dart';
import 'package:elif_ba_adasi/core/services/storage_service.dart';
import 'package:elif_ba_adasi/main.dart';
import 'package:elif_ba_adasi/models/user_progress_model.dart';
import 'package:elif_ba_adasi/shared/widgets/parental_gate.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sonsuz tekrar eden animasyonlar yüzünden pumpAndSettle yerine.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<ProviderContainer> pumpApp(WidgetTester tester) async {
  final storage = StorageService(await SharedPreferences.getInstance());
  final container = ProviderContainer(
    overrides: [storageServiceProvider.overrideWithValue(storage)],
  );
  addTearDown(container.dispose);
  // Gömülü fontları önceden yükle; aksi halde yükleme test bitince kare ister.
  await tester.runAsync(() async {
    for (final w in [400, 600, 700, 800, 900]) {
      GoogleFonts.nunito(fontWeight: FontWeight.values[w ~/ 100 - 1]);
    }
    GoogleFonts.scheherazadeNew();
    GoogleFonts.scheherazadeNew(fontWeight: FontWeight.w700);
    await GoogleFonts.pendingFonts();
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const ElifBaApp()),
  );
  return container;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    // Eklenti kanalları testte yok: TTS / ses çağrıları sessizce yutulsun.
    for (final name in [
      'flutter_tts',
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('ilk açılış: kaşif ve yaş seçimi haritaya götürür', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final container = await pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Elif-Ba Adası'), findsOneWidget);
    await tester.tap(find.text('Başlayalım'));
    await settle(tester);

    await tester.tap(find.text('Kerem'));
    await tester.pump();
    await tester.tap(find.text('Devam'));
    await settle(tester);

    await tester.tap(find.text('7–10 Yaş · Usta Kaşif'));
    await tester.pump();
    await tester.tap(find.text('Maceraya Başla'));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));

    final p = container.read(progressProvider);
    expect(p.avatar, ExplorerAvatar.kerem);
    expect(p.ageMode, AgeMode.big);

    // Harita: ilk ada açık, toplam yıldız 0.
    expect(find.text('Kaşif Kerem'), findsOneWidget);
    expect(find.byKey(const Key('total_stars')), findsOneWidget);
    expect(find.text('1. Başlangıç Kumsalı'), findsOneWidget);

    // Kalıcılık: aynı depodan tekrar okununca profil duruyor.
    final reloaded = StorageService(await SharedPreferences.getInstance())
        .loadProgress();
    expect(reloaded.avatar, ExplorerAvatar.kerem);

    // Ebeveyn kilidi açılır.
    await tester.tap(find.bySemanticsLabel('Ebeveyn alanı'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ebeveyn Kontrolü'), findsOneWidget);

    // Yazı tipi yüklemesinin tetiklediği son kareyi bitir.
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('ebeveyn kilidi yalnızca doğru cevapla açılır', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showParentalGate(context),
            child: const Text('aç'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();

    final q = tester
        .widget<Text>(find.byKey(const Key('parental_question')))
        .data!;
    final m = RegExp(r'(\d) × (\d)').firstMatch(q)!;
    final answer = int.parse(m.group(1)!) * int.parse(m.group(2)!);

    // Yanlış cevap
    await tester.tap(find.text('1'));
    await tester.tap(find.text('✓'));
    await tester.pump();
    expect(find.text('Yanlış cevap, yeni soru geldi.'), findsOneWidget);

    final q2 = tester
        .widget<Text>(find.byKey(const Key('parental_question')))
        .data!;
    final m2 = RegExp(r'(\d) × (\d)').firstMatch(q2)!;
    final answer2 = int.parse(m2.group(1)!) * int.parse(m2.group(2)!);
    expect(answer, greaterThanOrEqualTo(36));
    for (final d in '$answer2'.split('')) {
      await tester.tap(find.text(d).last);
    }
    await tester.tap(find.text('✓'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });
}
