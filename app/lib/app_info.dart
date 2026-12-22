/// What the game says about itself: Settings, support emails.
abstract final class AppInfo {
  static const name = 'Bubblop';
  static const studio = 'Elishakov Studio';

  /// The same as in pubspec.yaml (test/settings_screen_test.dart checks).
  static const version = '1.5.0';
  static const build = 15;

  static const email = 'elishakov.studio@gmail.com';
  static final privacyPolicy = Uri.parse('https://nicole292.github.io/bubblop/privacy.html');
}
