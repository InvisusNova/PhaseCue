import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges native desktop/mobile OS window chrome and deep links with Flutter.
class PlatformService {
  PlatformService({this.testMode = false});

  final bool testMode;

  static const MethodChannel _channel =
      MethodChannel('com.phasecue.phasecue/platform');

  bool _initialized = false;
  void Function(Uri uri)? _onDeepLink;

  Future<void> initialize({
    required void Function(Uri uri) onDeepLink,
  }) async {
    _onDeepLink = onDeepLink;
    if (testMode || kIsWeb) {
      _initialized = true;
      return;
    }

    if (!_initialized) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onDeepLink') {
          final raw = call.arguments;
          if (raw is String && raw.trim().isNotEmpty) {
            final uri = Uri.tryParse(raw.trim());
            if (uri != null) {
              _onDeepLink?.call(uri);
            }
          }
        }
      });
      _initialized = true;
    }

    try {
      final initial = await _channel.invokeMethod<String>('getInitialDeepLink');
      if (initial != null && initial.trim().isNotEmpty) {
        final uri = Uri.tryParse(initial.trim());
        if (uri != null) {
          _onDeepLink?.call(uri);
        }
      }
    } catch (_) {
      // Ignore on test runners or platforms without custom channel registration.
    }
  }

  Future<void> syncWindowTheme(String themePreference) async {
    if (testMode || kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('setWindowTheme', themePreference);
    } catch (_) {
      // Ignore on unsupported OS runners or during unit tests.
    }
  }
}
