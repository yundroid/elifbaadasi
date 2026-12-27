import 'package:elif_ba_adasi/core/router/app_router.dart';
import 'package:elif_ba_adasi/data/curriculum_data.dart';
import 'package:elif_ba_adasi/data/game_pools.dart';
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
            router.push(AppRoutes.game(island.id, g));
            await settle(tester);
            await tester.pump(const Duration(seconds: 4));
            expect(tester.takeException(), isNull, reason: '${island.id}/$g');
            router.pop();
            await settle(tester);
          }
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
