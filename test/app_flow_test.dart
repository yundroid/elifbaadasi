import 'package:elif_ba_adasi/core/router/app_router.dart';
import 'package:elif_ba_adasi/features/adult/adult_screens.dart';
import 'package:elif_ba_adasi/core/providers/app_providers.dart';
import 'package:elif_ba_adasi/core/services/storage_service.dart';
import 'package:elif_ba_adasi/main.dart';
import 'package:elif_ba_adasi/models/user_progress_model.dart';
import 'package:elif_ba_adasi/shared/widgets/parental_gate.dart';

import 'dart:convert';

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

  testWidgets('yetişkin: bölümler, anlatım ve sınav açılır', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final container = await pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 500));
    // İlk ekran: üç büyük giriş; yetişkin kartına dokununca ad sorulur.
    expect(find.byKey(const Key('entry_little')), findsOneWidget);
    expect(find.byKey(const Key('entry_big')), findsOneWidget);
    await tester.tap(find.byKey(const Key('entry_adult')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('name_field')), 'Ayşe');
    await tester.pump();
    await tester.tap(find.text('Öğrenmeye Başla'));
    await settle(tester);
    expect(container.read(progressProvider).adult, isTrue);
    expect(find.text('Merhaba Ayşe'), findsOneWidget);

    final router = container.read(routerProvider);
    for (final c in adultChapters) {
      if (c.id != 'sinav') {
        router.push(AppRoutes.adultChapter(c.id));
        await settle(tester);
        for (var i = 0; i < 30; i++) {
          final next = find.byKey(const Key('adult_next'));
          if (find.text('Bölüm Sınavı').evaluate().isNotEmpty) break;
          if (find.text('Bölümü Tamamla').evaluate().isNotEmpty) {
            // Sınavsız anlatım bölümü: tamamlayınca listeye döner.
            await tester.tap(next);
            await settle(tester);
            break;
          }
          await tester.tap(next);
          await settle(tester);
        }
        expect(tester.takeException(), isNull, reason: c.id);
        if (!c.hasQuiz) {
          expect(container.read(progressProvider).starsFor(c.unitId), 3);
          continue;
        }
        router.pop();
        await settle(tester);
      }
      router.push(AppRoutes.adultQuiz(c.id));
      await settle(tester);
      // İlk soruyu cevapla.
      final tile = find.byKey(const ValueKey('a0_0'));
      await tester.tap(tile);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull, reason: 'quiz ${c.id}');
      router.pop();
      await settle(tester);
    }
    await tester.scrollUntilVisible(
      find.byKey(const Key('to_child_mode')),
      300,
    );
    await tester.tap(find.byKey(const Key('to_child_mode')));
    await settle(tester);
    expect(container.read(progressProvider).adult, isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('ilk açılış: kaşif ve yaş seçimi haritaya götürür', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    final container = await pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Elif-Ba Adası'), findsOneWidget);
    expect(find.textContaining('Sürüm'), findsOneWidget);
    await tester.tap(find.byKey(const Key('entry_big')));
    await settle(tester);

    await tester.tap(find.text('Kerem'));
    await tester.pump();
    await tester.tap(find.text('Devam').hitTestable());
    await settle(tester);

    await tester.enterText(find.byKey(const Key('name_field')), 'Ahmet');
    await tester.pump();
    await tester.tap(find.text('Maceraya Başla'));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));

    final p = container.read(progressProvider);
    expect(p.avatar, ExplorerAvatar.kerem);
    expect(p.ageMode, AgeMode.big);
    expect(p.childName, 'Ahmet');
    expect(p.adult, isFalse);

    // Harita: ada açık, adıyla karşılanır.
    expect(find.text('Ahmet'), findsOneWidget);
    expect(find.textContaining('Merhaba Ahmet'), findsOneWidget);
    expect(find.byKey(const Key('total_stars')), findsOneWidget);
    expect(find.text('1. Başlangıç Kumsalı'), findsOneWidget);

    // Kalıcılık: aynı depodan tekrar okununca profil duruyor.
    final reloaded = StorageService(await SharedPreferences.getInstance())
        .loadProgress();
    expect(reloaded.avatar, ExplorerAvatar.kerem);

    // Ebeveyn kilidi açılır.
    await tester.tap(find.byKey(const Key('settings_button')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Rehberini seç'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('guide_cat')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('guide_cat')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(container.read(progressProvider).guide, GuideCharacter.cat);
    // Rehbere yeni ad ver.
    await tester.ensureVisible(find.byKey(const Key('guide_rename')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('guide_rename')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byKey(const Key('guide_name_field')), 'Minnoş');
    await tester.tap(find.byKey(const Key('guide_name_save')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(container.read(progressProvider).guideName(), 'Minnoş');
    expect(
      container.read(progressProvider).guideName(GuideCharacter.owl),
      'Bilge Baykuş',
    );
    expect(find.textContaining('Minnoş'), findsWidgets);
    await tester.ensureVisible(find.byKey(const Key('parent_area')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('parent_area')));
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

  testWidgets('sesli okuma: yanlış kelime kırmızı, doğrusu dinlenir', (
    tester,
  ) async {
    const speech = MethodChannel('plugin.csdcorp.com/speech_to_text');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var listenCalls = 0;
    messenger.setMockMethodCallHandler(speech, (call) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'listen':
          listenCalls++;
          return true;
        case 'locales':
          return ['ar_SA:Arabic'];
        default:
          return null;
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(speech, null));

    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'elifba.progress.v1':
          '{"avatar":"kerem","childName":"Ali","ageMode":"big"}',
    });
    final container = await pumpApp(tester);
    await settle(tester);
    container.read(routerProvider).push('/surahs');
    await settle(tester);
    await tester.tap(find.byKey(const Key('read_aloud_1')));
    await settle(tester);
    expect(find.byKey(const Key('read_mic')), findsOneWidget);

    await tester.tap(find.byKey(const Key('read_mic')));
    await settle(tester);
    expect(listenCalls, 1);

    Future<void> platform(String method, Object args) =>
        messenger.handlePlatformMessage(
          speech.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, args),
          ),
          (_) {},
        );

    // Telefon, çocuk daha başlamadan dinlemeyi kapattı: "duyamadım"
    // denmemeli, dinleme kendiliğinden yeniden başlamalı.
    await platform('notifyStatus', 'listening');
    await platform(
      'notifyError',
      '{"errorMsg":"error_no_match","permanent":false}',
    );
    await platform('notifyStatus', 'notListening');
    await platform('notifyStatus', 'done');
    await settle(tester);
    expect(find.text('Yanlış: 0'), findsNothing);
    expect(
      find.textContaining('Seni duyamadım'),
      findsNothing,
      reason: 'Konuşmaya başlamadan kapanmamalı',
    );
    expect(listenCalls, greaterThanOrEqualTo(2));
    Future<void> heard(String words, {bool last = false}) => platform(
      'textRecognition',
      jsonEncode({
        'alternates': [
          {'recognizedWords': words, 'confidence': 0.9},
        ],
        'resultType': last ? 2 : 1,
      }),
    );

    // Ses seviyesi göstergesi mikrofonun ses aldığını gösterir.
    await platform('notifyStatus', 'listening');
    await platform('soundLevelChange', 8.0);
    await tester.pump();
    expect(find.text('Sesin geliyor'), findsOneWidget);

    // Sübhaneke: çocuk "Allâhümme" yerine "er-Rahmân" dedi. Okurken nefes
    // aldı, telefon dinlemeyi kapattı: dua yarıda kesilmemeli, ikinci
    // parça birincinin devamı sayılmalı.
    final before = listenCalls;
    await platform('notifyStatus', 'listening');
    await heard('سبحانك', last: true);
    await platform('notifyStatus', 'notListening');
    await platform('notifyStatus', 'done');
    await settle(tester);
    expect(find.text('Yanlış: 0'), findsNothing, reason: 'Nefeste bitmemeli');
    expect(listenCalls, greaterThan(before));
    await platform('notifyStatus', 'listening');
    await heard('الرحمن وبحمدك');
    await tester.pump();
    expect(find.textContaining('سبحانك الرحمن'), findsWidgets);
    // Kırmızı düğme: duyulanla biter.
    await tester.tap(find.byKey(const Key('read_mic')));
    await settle(tester);
    expect(find.text('Yanlış: 1'), findsOneWidget);
    expect(find.text('Doğru: 2'), findsOneWidget);
    expect(find.byKey(const Key('read_listen_correct')), findsOneWidget);
    await tester.tap(find.byKey(const Key('read_listen_correct')));
    await settle(tester);
    expect(tester.takeException(), isNull);
    // Kalan karaoke / dinleme zamanlayıcıları bitsin.
    Navigator.of(tester.element(find.byKey(const Key('read_mic')))).pop();
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('harf dersi çizgi filmle başlar, sonra keşfe geçer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'elifba.progress.v1':
          '{"avatar":"elif","childName":"Ali","ageMode":"little"}',
    });
    final container = await pumpApp(tester);
    await settle(tester);
    container.read(routerProvider).push('/lesson/be');
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('cartoon_done')), findsOneWidget);
    expect(find.textContaining('Altımda bir nokta var'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cartoon_replay')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('cartoon_done')));
    await settle(tester);
    expect(find.byKey(const Key('cartoon_done')), findsNothing);
    expect(find.text('Devam'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('yetişkin: Kur’an bölümü sade sayfa, çocuk ekranı açılmaz', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'elifba.progress.v1': '{"childName":"Ayşe","ageMode":"big","adult":true,"guide":"teacherM"}',
    });
    final container = await pumpApp(tester);
    await settle(tester);
    final router = container.read(routerProvider);
    router.push('/adult/quran');
    await settle(tester);
    expect(find.text('Namaz Duaları'), findsOneWidget);
    expect(find.text('Deniz Feneri'), findsNothing);
    await tester.tap(find.byKey(const Key('reading_ettehiyyatu')));
    await settle(tester);
    expect(find.byKey(const Key('reading_mic_1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('reading_listen_1')));
    await settle(tester);
    await tester.scrollUntilVisible(find.byKey(const Key('reading_done')), 300);
    await tester.tap(find.byKey(const Key('reading_done')));
    await settle(tester);
    expect(container.read(progressProvider).starsFor('ettehiyyatu'), 3);
    await tester.scrollUntilVisible(
      find.byKey(const Key('reading_ayetelkursi')),
      300,
    );
    await tester.tap(find.byKey(const Key('reading_ayetelkursi')));
    await settle(tester);
    expect(find.textContaining('Âyetü’l-Kürsî'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });
}
