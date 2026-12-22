import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';

/// Opens things outside the game: the player's email app and web pages.
abstract final class Links {
  /// Opens [uri]. Tests replace it.
  static Future<bool> Function(Uri uri) open = _open;

  static Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint("Couldn't open $uri: $e");
      return false;
    }
  }

  /// An email to the studio. It names the game's version, so a problem can
  /// be found again; nothing about the player is added.
  static Uri email({required String subject, String body = ''}) {
    final fields = {
      'subject': '$subject (${AppInfo.name} ${AppInfo.version})',
      if (body.isNotEmpty) 'body': body,
    };
    return Uri(
      scheme: 'mailto',
      path: AppInfo.email,
      // Not queryParameters: email apps show its "+" for a space as it is.
      query: [for (final e in fields.entries) '${e.key}=${Uri.encodeComponent(e.value)}'].join('&'),
    );
  }
}
