import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform {
  final String root;

  _FakePathProvider(this.root);

  @override
  Future<String?> getTemporaryPath() async => root;

  @override
  Future<String?> getApplicationSupportPath() async => root;

  @override
  Future<String?> getApplicationCachePath() async => root;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() {
    tempDir = Directory.systemTemp.createTempSync('profile_save_test');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
  });

  tearDownAll(() {
    try {
      tempDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('Profile.saveFile', () {
    // EditProfileView relies on this throwing rather than silently
    // succeeding, so a caller-level try/catch can surface the failure.
    test('rejects an invalid config without touching the saved file', () async {
      final profile = Profile.normal(label: 'p');
      final bytes = Uint8List.fromList(utf8.encode('bad: ['));

      await expectLater(
        profile.saveFile(bytes, validate: (_) async => 'invalid config'),
        throwsA(
          isA<MessageException>().having(
            (e) => e.message,
            'message',
            'invalid config',
          ),
        ),
      );

      final savedFile = await profile.file;
      expect(await savedFile.length(), 0);
    });

    test('copies validated bytes and stamps the update time', () async {
      final profile = Profile.normal(label: 'p');
      final bytes = Uint8List.fromList(utf8.encode('proxies: []'));

      final saved = await profile.saveFile(bytes, validate: (_) async => '');

      expect(saved.lastUpdateDate, isNotNull);
      final savedFile = await profile.file;
      expect(await savedFile.readAsString(), 'proxies: []');
    });

    test('preserves a selected node when only its name changes', () async {
      final profile = Profile.normal(label: 'p').copyWith(
        selectedMap: {'Selector': 'node|962GB|338D', 'Other': 'DIRECT'},
      );
      final savedFile = await profile.file;
      await savedFile.writeAsString('''
proxies:
  - name: node|962GB|338D
    type: vless
    server: example.com
    port: 443
    tls: true
    alpn: [h2, http/1.1]
''');
      final bytes = Uint8List.fromList(
        utf8.encode('''
proxies:
  - port: 443
    name: node|932GB|337D
    server: example.com
    type: vless
    tls: true
    alpn: [h2, http/1.1]
'''),
      );

      final saved = await profile.saveFile(bytes, validate: (_) async => '');

      expect(saved.selectedMap, {
        'Selector': 'node|932GB|337D',
        'Other': 'DIRECT',
      });
      expect(await savedFile.readAsBytes(), bytes);
    });

    for (final scenario in {
      'changed endpoint': [
        {'name': 'new', 'type': 'vless', 'server': 'other.example'},
      ],
      'ambiguous identity': [
        {'name': 'new-a', 'type': 'vless', 'server': 'example.com'},
        {'name': 'new-b', 'type': 'vless', 'server': 'example.com'},
      ],
      'existing name': [
        {'name': 'old', 'type': 'vless', 'server': 'other.example'},
        {'name': 'new', 'type': 'vless', 'server': 'example.com'},
      ],
    }.entries) {
      test('does not migrate selection for ${scenario.key}', () async {
        final profile = Profile.normal(
          label: 'p',
        ).copyWith(selectedMap: {'Selector': 'old'});
        await (await profile.file).writeAsString(
          jsonEncode({
            'proxies': [
              {'name': 'old', 'type': 'vless', 'server': 'example.com'},
            ],
          }),
        );
        final bytes = Uint8List.fromList(
          utf8.encode(jsonEncode({'proxies': scenario.value})),
        );

        final saved = await profile.saveFile(bytes, validate: (_) async => '');

        expect(saved.selectedMap, profile.selectedMap);
      });
    }
  });
}
