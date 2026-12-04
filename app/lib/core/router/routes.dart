/// 画面の URL。Web ではそのままブラウザのアドレスになる。
abstract final class AppRoutes {
  static const splash = '/splash';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const onboarding = '/onboarding';

  // 下部ナビゲーションの4タブ
  static const home = '/home';
  static const room = '/room';
  static const messages = '/messages';
  static const myPage = '/me';

  static const settings = '/settings';
  static const editProfile = '/settings/profile';
  static const notificationSettings = '/settings/notifications';
  static const accountSettings = '/settings/account';

  static String chat(String roomId) => '/rooms/$roomId/chat';
  static String roomInfo(String roomId) => '/rooms/$roomId/info';
  static String challenge(String challengeId) => '/challenges/$challengeId';
  static String invite(String code) => '/invite/$code';
}
