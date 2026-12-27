import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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
import '../../features/mini_games/mini_games_hub_screen.dart';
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
  static String game(String islandId, String gameId) =>
      '/island/$islandId/games/$gameId';
  static String harakat(String islandId) => '/harakat/$islandId';
  static const words = '/words';
  static const surahs = '/surahs';
  static const parent = '/parent';
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(
    progressProvider.select((p) => p.hasProfile),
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
      if (hasProfile && atOnboarding) return AppRoutes.map;
      return null;
    },
    routes: [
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
                path: 'balloons',
                builder: (_, s) =>
                    SoundBalloonsGame(islandId: s.pathParameters['islandId']!),
              ),
              GoRoute(
                path: 'dots',
                builder: (_, s) =>
                    DotHunterGame(islandId: s.pathParameters['islandId']!),
              ),
              GoRoute(
                path: 'memory',
                builder: (_, s) =>
                    MemoryChestGame(islandId: s.pathParameters['islandId']!),
              ),
              GoRoute(
                path: 'marks',
                builder: (_, s) =>
                    HarakatMasterGame(islandId: s.pathParameters['islandId']!),
              ),
              GoRoute(
                path: 'missing',
                builder: (_, s) =>
                    MissingPieceGame(islandId: s.pathParameters['islandId']!),
              ),
              GoRoute(
                path: 'race',
                builder: (_, s) =>
                    LetterRaceGame(islandId: s.pathParameters['islandId']!),
              ),
              GoRoute(
                path: 'match',
                builder: (_, s) =>
                    LetterMatchGame(islandId: s.pathParameters['islandId']!),
              ),
              GoRoute(
                path: 'fish',
                builder: (_, s) =>
                    FishCatchGame(islandId: s.pathParameters['islandId']!),
              ),
              GoRoute(
                path: 'quiz',
                builder: (_, s) =>
                    GrandQuizGame(islandId: s.pathParameters['islandId']!),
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
