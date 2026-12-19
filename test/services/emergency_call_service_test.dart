import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/services/services.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  test('launches tel: URI directly when dialer handles the intent', () async {
    Uri? launchedUri;
    LaunchMode? launchedMode;
    String? copiedText;

    final service = EmergencyCallService(
      urlLauncher: (uri, {mode = LaunchMode.externalApplication}) async {
        launchedUri = uri;
        launchedMode = mode;
        return true;
      },
      clipboardWriter: (text) async {
        copiedText = text;
      },
    );

    final result = await service.callNumber('1122');
    expect(result.status, EmergencyCallStatus.launchedDialer);
    expect(launchedUri.toString(), 'tel:1122');
    expect(launchedMode, LaunchMode.externalApplication);
    expect(copiedText, isNull);
  });

  test('falls back to clipboard when launcher returns false', () async {
    String? copiedText;

    final service = EmergencyCallService(
      urlLauncher: (uri, {mode = LaunchMode.externalApplication}) async => false,
      clipboardWriter: (text) async {
        copiedText = text;
      },
    );

    final result = await service.callNumber('1199');
    expect(result.status, EmergencyCallStatus.copiedToClipboard);
    expect(result.number, '1199');
    expect(copiedText, '1199');
  });

  test('falls back to clipboard when launcher throws an exception', () async {
    String? copiedText;

    final service = EmergencyCallService(
      urlLauncher: (uri, {mode = LaunchMode.externalApplication}) async {
        throw Exception('No handler');
      },
      clipboardWriter: (text) async {
        copiedText = text;
      },
    );

    final result = await service.callNumber('1122');
    expect(result.status, EmergencyCallStatus.copiedToClipboard);
    expect(copiedText, '1122');
  });
}
