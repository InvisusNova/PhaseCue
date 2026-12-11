import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/utils/url_validator.dart';

/// Handles safe opening, copying, and OS sharing of external URLs and local files.
class ResourceLauncherService {
  Future<bool> openUrl(
    String rawUrl, {
    bool preferInAppBrowser = true,
  }) async {
    final validation = UrlValidator.validate(rawUrl);
    if (!validation.isValid) return false;

    final uri = Uri.parse(validation.normalizedUrl);
    final supportsInApp =
        !kIsWeb && (Platform.isAndroid || Platform.isIOS);

    final mode = (preferInAppBrowser && supportsInApp)
        ? LaunchMode.inAppBrowserView
        : LaunchMode.externalApplication;

    try {
      final launched = await launchUrl(uri, mode: mode);
      if (launched) return true;
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      try {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        return false;
      }
    }
  }

  Future<bool> openLocalFileExternally(String filePath) async {
    if (kIsWeb || filePath.isEmpty) return false;
    final file = File(filePath);
    if (!await file.exists()) return false;
    try {
      if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        final uri = Uri.file(filePath);
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      // On mobile, share_plus lets the user open/view PDF in any installed external viewer safely
      // without needing insecure file:// URIs across Android SDK 24+.
      await SharePlus.instance.share(
        ShareParams(files: [XFile(filePath)]),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> copyLink(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
  }

  Future<void> shareLink({
    required String title,
    required String url,
  }) async {
    try {
      await SharePlus.instance.share(
        ShareParams(text: '$title\n$url'),
      );
    } catch (_) {}
  }

  Future<bool> shareLocalFile({
    required String filePath,
    String? subject,
  }) async {
    if (kIsWeb || filePath.isEmpty) return false;
    try {
      final exists = await File(filePath).exists();
      if (!exists) return false;
      if (Platform.isLinux) {
        return await openLocalFileExternally(filePath);
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath)],
          subject: subject,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
