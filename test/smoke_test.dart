import 'package:elif_ba_adasi/core/router/app_router.dart';
import 'package:elif_ba_adasi/data/curriculum_data.dart';
import 'package:elif_ba_adasi/data/game_pools.dart';
import 'package:elif_ba_adasi/data/rhymes_data.dart';
import 'package:elif_ba_adasi/features/map/widgets/island_sheet.dart';
import 'package:elif_ba_adasi/models/island_model.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_flow_test.dart' show pumpApp, settle;

/// Her adayı ve her oyunu açar: hiçbir ekran hata vermemeli.
void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    for (final n in [
      'flutter_tts',
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(n), (_) async => null);
    }
  });

  for (final big in [false, true]) {
    testWidgets(
      'bütün adalar ve oyunlar açılıyor (${big ? 'usta' : 'minik'})',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'elifba.progress.v1':
              '{"avatar":"kerem","ageMode":"${big ? 'big' : 'little'}"}',
        });
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 2.6;
        addTearDown(tester.view.reset);

        final container = await pumpApp(tester);
        await settle(tester);
        final router = container.read(routerProvider);

        for (final island in CurriculumRepository.islands) {
          if (island.section != IslandSection.surahs &&
              island.section != IslandSection.funfair) {
            showIslandSheet(
              tester.element(find.byType(Scaffold).first),
              island,
            );
            await settle(tester);
            expect(find.byType(IslandSheet), findsOneWidget, reason: island.id);
            Navigator.of(tester.element(find.byType(IslandSheet))).pop();
            await settle(tester);
          }
          for (final g in GamePools.gamesFor(island)) {
            final leveled = GamePools.leveled(g);
            for (final level in leveled ? const [1, 75] : const [1]) {
              router.push(AppRoutes.game(island.id, g, level: level));
              await settle(tester);
              await tester.pump(const Duration(seconds: 4));
              expect(
                tester.takeException(),
                isNull,
                reason: '${island.id}/$g/$level',
              );
              router.pop();
              await settle(tester);
            }
            if (leveled && island.section != IslandSection.funfair) {
              router.push(AppRoutes.levels(island.id, g));
              await settle(tester);
              expect(tester.takeException(), isNull, reason: 'levels/$g');
              router.pop();
              await settle(tester);
            }
          }
        }
        // Şans Çarkı birkaç kez çevrilir.
        router.push(AppRoutes.game('island_12', GamePools.wheel));
        await settle(tester);
        for (var k = 0; k < 3; k++) {
          final spin = find.text('Çevir!');
          if (spin.evaluate().isNotEmpty) await tester.tap(spin);
          await tester.pump(const Duration(seconds: 5));
          expect(tester.takeException(), isNull, reason: 'wheel spin $k');
        }
        router.pop();
        await settle(tester);
        router.push(AppRoutes.rhymes);
        await settle(tester);
        for (final r in RhymesData.all) {
          router.push(AppRoutes.rhyme(r.id));
          await settle(tester);
          await tester.tap(find.byKey(const Key('rhyme_together')));
          await tester.pump(const Duration(seconds: 3));
          expect(tester.takeException(), isNull, reason: 'rhyme ${r.id}');
          router.pop();
          await settle(tester);
        }
        router.pop();
        await settle(tester);
        await tester.pumpWidget(const SizedBox());
        // Tekerlemenin "sıra sende" beklemesi gibi gecikmeler bitsin.
        await tester.pump(const Duration(seconds: 20));
      },
    );
  }
}
