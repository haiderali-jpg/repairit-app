import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Outcome of attempting to dial an emergency helpline.
enum EmergencyCallStatus {
  launchedDialer,
  copiedToClipboard,
}

/// Typed result returned by [EmergencyCallService.callNumber].
class EmergencyCallResult {
  /// Creates an emergency call result.
  const EmergencyCallResult({
    required this.status,
    required this.number,
    required this.message,
  });

  /// Whether the dialer opened or the number fell back to the clipboard.
  final EmergencyCallStatus status;

  /// Helpline number dialed or copied.
  final String number;

  /// Short plain-English status text for SnackBar feedback.
  final String message;
}

/// Signature for injectable URL launch functions used in tests.
typedef UrlLaunchFn = Future<bool> Function(Uri uri, {LaunchMode mode});

/// Signature for injectable clipboard copy functions used in tests.
typedef ClipboardWriteFn = Future<void> Function(String text);

/// Launches `tel:` emergency calls with automatic clipboard fallback.
class EmergencyCallService {
  /// Creates an emergency call service with optional test overrides.
  EmergencyCallService({
    UrlLaunchFn? urlLauncher,
    ClipboardWriteFn? clipboardWriter,
  })  : _urlLauncher = urlLauncher ?? _defaultLaunch,
        _clipboardWriter = clipboardWriter ?? _defaultCopy;

  final UrlLaunchFn _urlLauncher;
  final ClipboardWriteFn _clipboardWriter;

  /// Attempts to open the device dialer for [number] (for example, `1122` or
  /// `1199`). Falls back to copying [number] to the clipboard if no dialer
  /// handles `tel:` intents.
  Future<EmergencyCallResult> callNumber(String number) async {
    final clean = number.trim();
    final telUri = Uri(scheme: 'tel', path: clean);

    try {
      final launched = await _urlLauncher(
        telUri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) {
        return EmergencyCallResult(
          status: EmergencyCallStatus.launchedDialer,
          number: clean,
          message: 'Opening dialer for $clean.',
        );
      }
    } catch (_) {
      // Fall through cleanly to clipboard fallback.
    }

    await _clipboardWriter(clean);
    return EmergencyCallResult(
      status: EmergencyCallStatus.copiedToClipboard,
      number: clean,
      message: 'No dialer available. Copied $clean to clipboard.',
    );
  }

  static Future<bool> _defaultLaunch(Uri uri, {LaunchMode mode = LaunchMode.externalApplication}) {
    return launchUrl(uri, mode: mode);
  }

  static Future<void> _defaultCopy(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }
}
