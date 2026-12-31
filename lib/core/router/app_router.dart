import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/adult/adult_quran_screen.dart';
import '../../features/adult/adult_screens.dart';
import '../../features/harakat_words/harakat_lesson_screen.dart';
import '../../features/harakat_words/word_builder_screen.dart';
import '../../features/letter_lesson/letter_lesson_screen.dart';
import '../../features/map/island_map_screen.dart';
import '../../features/mini_games/dot_hunter_game.dart';
import '../../features/mini_games/fish_catch_game.dart';
import '../../features/mini_games/grand_quiz_game.dart';
import '../../features/mini_games/harakat_master_game.dart';
import '../../features/mini_games/letter_match_game.dart';
import '../../features/mini_games/letter_race_game.dart';
import '../../features/mini_games/missing_piece_game.dart';
import '../../features/mini_games/memory_chest_game.dart';
import '../../features/mini_games/level_select_screen.dart';
import '../../features/mini_games/mini_games_hub_screen.dart';
import '../../features/mini_games/mole_whack_game.dart';
import '../../features/mini_games/letter_wheel_game.dart';
import '../../data/game_pools.dart';
import '../../features/mini_games/sound_balloons_game.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/parent_dashboard/parent_dashboard_screen.dart';
import '../../features/surahs/surah_player_screen.dart';
import '../providers/app_providers.dart';

abstract final class AppRoutes {
  static const onboarding = '/onboarding';
  static const map = '/';
  static String lesson(String letterId) => '/lesson/$letterId';
  static String games(String islandId) => '/island/$islandId/games';
  static String game(String islandId, String gameId, {int? level}) =>
      '/island/$islandId/games/$gameId${level == null ? '' : '?level=$level'}';
  static String levels(String islandId, String gameId) =>
      '/island/$islandId/games/levels/$gameId';
  static String harakat(String islandId) => '/harakat/$islandId';
  static const words = '/words';
  static const surahs = '/surahs';
  static const parent = '/parent';
  static const adult = '/adult';
  static String adultChapter(String id) => '/adult/chapter/$id';
  static String adultQuiz(String id) => '/adult/quiz/$id';
  static const adultQuran = '/adult/quran';
  static String adultReading(String id) => '/adult/quran/$id';
}

/// Oyun kimliğinden ekranı kurar. Seviye değişince ekran yeniden kurulsun
/// diye anahtar seviyeyi içerir.
Widget buildGameScreen(String gameId, String islandId, int level) {
  final key = ValueKey('$islandId:$gameId:$level');
  return switch (gameId) {
    GamePools.balloons => SoundBalloonsGame(
      key: key,
      islandId: islandId,
      level: level,
    ),
    GamePools.dots => DotHunterGame(key: key, islandId: islandId, level: level),
    GamePools.memory => MemoryChestGame(
      key: key,
      islandId: islandId,
      level: level,
    ),
    GamePools.marks => HarakatMasterGame(
      key: key,
      islandId: islandId,
      level: level,
    ),
    GamePools.missing => MissingPieceGame(
      key: key,
      islandId: islandId,
      level: level,
    ),
    GamePools.race => LetterRaceGame(
      key: key,
      islandId: islandId,
      level: level,
    ),
    GamePools.match => LetterMatchGame(
      key: key,
      islandId: islandId,
      level: level,
    ),
    GamePools.fish => FishCatchGame(key: key, islandId: islandId, level: level),
    GamePools.mole => MoleWhackGame(key: key, islandId: islandId, level: level),
    GamePools.wheel => LetterWheelGame(
      key: key,
      islandId: islandId,
      level: level,
    ),
    _ => GrandQuizGame(key: key, islandId: islandId),
  };
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(
    progressProvider.select((p) => (p.hasProfile, p.adult)),
    (_, _) => refresh.value++,
  );
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.map,
    refreshListenable: refresh,
    redirect: (context, state) {
      final hasProfile = ref.read(progressProvider).hasProfile;
      final atOnboarding = state.matchedLocation == AppRoutes.onboarding;
      if (!hasProfile && !atOnboarding) return AppRoutes.onboarding;
      final adult = ref.read(progressProvider).adult;
      final loc = state.matchedLocation;
      if (hasProfile && atOnboarding) {
        return adult ? AppRoutes.adult : AppRoutes.map;
      }
      // Yetişkin modunda ana sayfa sade bölüm listesidir.
      if (adult && loc == AppRoutes.map) return AppRoutes.adult;
      if (!adult && loc.startsWith(AppRoutes.adult)) return AppRoutes.map;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.adult,
        builder: (_, _) => const AdultHomeScreen(),
        routes: [
          GoRoute(
            path: 'chapter/:id',
            builder: (_, s) =>
                AdultChapterScreen(chapterId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: 'quran',
            builder: (_, _) => const AdultQuranScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, s) =>
                    AdultReadingScreen(id: s.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: 'quiz/:id',
            builder: (_, s) => AdultQuizScreen(
              key: UniqueKey(),
              chapterId: s.pathParameters['id']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.map,
        builder: (_, _) => const IslandMapScreen(),
        routes: [
          GoRoute(
            path: 'lesson/:letterId',
            builder: (_, s) => LetterLessonScreen(
              key: ValueKey(s.pathParameters['letterId']),
              letterId: s.pathParameters['letterId']!,
            ),
          ),
          GoRoute(
            path: 'island/:islandId/games',
            builder: (_, s) => MiniGamesHubScreen(
              key: ValueKey(s.pathParameters['islandId']),
              islandId: s.pathParameters['islandId']!,
            ),
            routes: [
              GoRoute(
                path: 'levels/:gameId',
                builder: (_, s) => LevelSelectScreen(
                  islandId: s.pathParameters['islandId']!,
                  gameId: s.pathParameters['gameId']!,
                ),
              ),
              GoRoute(
                path: ':gameId',
                builder: (_, s) {
                  final level =
                      int.tryParse(s.uri.queryParameters['level'] ?? '') ?? 1;
                  return buildGameScreen(
                    s.pathParameters['gameId']!,
                    s.pathParameters['islandId']!,
                    level,
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: 'harakat/:islandId',
            builder: (_, s) => HarakatLessonScreen(
              key: ValueKey(s.pathParameters['islandId']),
              islandId: s.pathParameters['islandId']!,
            ),
          ),
          GoRoute(path: 'words', builder: (_, _) => const WordBuilderScreen()),
          GoRoute(path: 'surahs', builder: (_, _) => const SurahPlayerScreen()),
          GoRoute(
            path: 'parent',
            builder: (_, _) => const ParentDashboardScreen(),
          ),
        ],
      ),
    ],
  );
});
