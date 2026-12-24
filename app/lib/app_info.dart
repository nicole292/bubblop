import 'package:flutter/foundation.dart';

/// What the game says about itself: Settings, support emails.
abstract final class AppInfo {
  static const package = 'com.bubblop.game';

  /// The number in the App Store link, once the game is there.
  static const appStoreId = '';

  static const name = 'Bubblop';
  static const studio = 'Elishakov Studio';

  /// The same as in pubspec.yaml (test/settings_screen_test.dart checks).
  static const version = '1.6.0';
  static const build = 16;

  static const email = 'elishakov.studio@gmail.com';
  static final privacyPolicy = Uri.parse('https://nicole292.github.io/bubblop/privacy.html');

  /// The game's page in this phone's store, or null where there is none.
  static Uri? get store => switch (defaultTargetPlatform) {
        _ when kIsWeb => null,
        TargetPlatform.android || TargetPlatform.windows => Uri.parse('https://play.google.com/store/apps/details?id=$package'),
        TargetPlatform.iOS when appStoreId != '' => Uri.parse('https://apps.apple.com/app/id$appStoreId'),
        _ => null,
      };
}
