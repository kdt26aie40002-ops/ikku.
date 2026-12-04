import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/router/routes.dart';
import '../data/models/app_user.dart';
import '../data/providers.dart';
import '../features/auth/onboarding_screen.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/auth/sign_up_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/challenge/challenge_screen.dart';
import '../features/chat/chat_list_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/home/home_screen.dart';
import '../features/home/join_room_screen.dart';
import '../features/mypage/my_page_screen.dart';
import '../features/room/room_info_screen.dart';
import '../features/room/room_tab_screen.dart';
import '../features/settings/account_settings_screen.dart';
import '../features/settings/edit_profile_screen.dart';
import '../features/settings/notification_settings_screen.dart';
import '../features/settings/settings_screen.dart';
import 'main_shell.dart';
import 'not_found_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // ログイン状態が変わったら、行き先を判定し直す
  final authChanged = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) => authChanged.value++);

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: authChanged,
    redirect: (context, state) => _redirect(ref.read(authStateProvider), state),
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => AppRoutes.home),
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(path: AppRoutes.signUp, builder: (_, _) => const SignUpScreen()),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.room,
                builder: (_, _) => const RoomTabScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.messages,
                builder: (_, _) => const ChatListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.myPage,
                builder: (_, _) => const MyPageScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/rooms/:roomId/chat',
        builder: (_, state) =>
            ChatScreen(roomId: state.pathParameters['roomId']!),
      ),
      GoRoute(
        path: '/rooms/:roomId/info',
        builder: (_, state) =>
            RoomInfoScreen(roomId: state.pathParameters['roomId']!),
      ),
      GoRoute(
        path: '/challenges/:challengeId',
        pageBuilder: (_, state) => _eventPage(
          state,
          ChallengeScreen(challengeId: state.pathParameters['challengeId']!),
        ),
      ),
      GoRoute(
        path: '/invite/:code',
        builder: (_, state) =>
            JoinRoomScreen(initialCode: state.pathParameters['code']),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'profile',
            builder: (_, _) => const EditProfileScreen(),
          ),
          GoRoute(
            path: 'notifications',
            builder: (_, _) => const NotificationSettingsScreen(),
          ),
          GoRoute(
            path: 'account',
            builder: (_, _) => const AccountSettingsScreen(),
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    authChanged.dispose();
  });
  return router;
});

const _authRoutes = {AppRoutes.signIn, AppRoutes.signUp};
const _entryRoutes = {..._authRoutes, AppRoutes.onboarding, AppRoutes.splash};

/// ログイン状態に合わせて行き先を決める。
///
/// 招待リンクなどを開いたときは、ログインやプロフィール設定のあとに
/// 元の画面へ戻れるよう、行き先を `from` に覚えておく。
String? _redirect(AsyncValue<AppUser?> auth, GoRouterState state) {
  final location = state.matchedLocation;
  final from = state.uri.queryParameters['from'];
  // 今いる画面か、覚えておいた行き先
  final target = _entryRoutes.contains(location) ? from : state.uri.toString();

  if (!auth.hasValue && !auth.hasError) {
    return location == AppRoutes.splash
        ? null
        : _withFrom(AppRoutes.splash, target);
  }

  final user = auth.value;
  if (user == null) {
    return _authRoutes.contains(location)
        ? null
        : _withFrom(AppRoutes.signIn, target);
  }
  if (!user.hasProfile) {
    return location == AppRoutes.onboarding
        ? null
        : _withFrom(AppRoutes.onboarding, target);
  }
  if (_entryRoutes.contains(location)) {
    return _isAppLocation(from) ? from : AppRoutes.home;
  }
  return null;
}

String _withFrom(String path, String? from) {
  if (!_isAppLocation(from) || from == AppRoutes.home) return path;
  return Uri(path: path, queryParameters: {'from': from}).toString();
}

/// アプリ内の画面の URL か（外部サイトや、ログイン画面同士の行き来は除く）。
bool _isAppLocation(String? location) {
  if (location == null || !location.startsWith('/') || location.startsWith('//')) {
    return false;
  }
  return !_entryRoutes.contains(Uri.parse(location).path);
}

/// 「強制ここで一句！」画面は、下からふわっと出す。
CustomTransitionPage<void> _eventPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
